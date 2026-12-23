"""Small, fixed-command bridge between the Qt launcher and local desktop apps."""
import fcntl
import json
import os
from pathlib import Path
import subprocess
import sys
import re
import secrets
import tempfile
import time

import account
import authme
import engine
import vault

HOME = Path.home()
SOUL = 'com.soulfiremc.soulfire'
STUDIO = HOME/'Projects/SoulFire-Studio/launch'
STATE = HOME/'.local/state/BoraiRelease'
RAM_CHOICES = (2,4,6,8,12,16)
FLATPAK = ['flatpak', 'run', '--user']

BACKGROUNDS = ('marsh','aurora','sakura','summit','cove','ember')
ART = ('marsh','aurora','sakura','summit','cove','ember','blossom','riders','meadow','valley','chaos','portal')


def migrate_key(value):
    return value.replace('oneclient:', 'geni:', 1) if isinstance(value,str) and value.startswith('oneclient:') else value


def saved_profiles(state):
    result = {}
    raw = state.get('profiles')
    for key, entry in raw.items() if isinstance(raw,dict) else ():
        variant, _, version = key.partition(':')
        if (variant.startswith('geni_') and engine.is_geni(variant) and version in engine.VERSIONS
                and isinstance(entry,dict) and entry.get('art') in ART
                and isinstance(entry.get('name'),str) and 0<len(entry['name'])<=32):
            result[key] = dict(name=entry['name'],art=entry['art'])
    return result


def profile_name(raw, profiles, editing=None):
    name = raw.strip()
    if (not re.fullmatch(r'[\w .+()_-]{1,32}',name) or not any(c.isalnum() for c in name)
            or any(name.casefold()==p['name'].casefold() for key,p in profiles.items() if key!=editing)):
        raise engine.LaunchError('Wybierz unikalną nazwę profilu (1–32 znaki).')
    return name


def catalog(profiles=None):
    items = []
    descriptions = {
        'native':'Czysta wersja gry z osobnymi światami i ustawieniami.',
        'fabric':'Fabric Loader 0.20.1 i Fabric API. Własne mody dodasz w folderze profilu.',
        'adrenaline':'Pakiet 35 modów z In-Game Account Switcher.',
        'geni':'Lekki zestaw Fabric z Sodium, Lithium i FerriteCore.',
        'authme':'Adrenaline z Auth Me do odświeżania sesji w grze.',
    }
    scenes = {'fabric:1.21.11':'blossom', 'fabric:26.2':'cove', 'adrenaline:26.2':'riders', 'authme:26.2':'chaos',
              'geni:26.2':'aurora','geni:26.1.2':'sakura','geni:1.21.11':'summit'}
    profiles = profiles or {}
    games = {**engine.PROFILES, **{key:p['name'] for key,p in profiles.items()}}
    for key,title in games.items():
        variant,version = key.split(':')
        major = engine.VERSIONS[version][0]
        loader = 'Vanilla' if variant=='native' else 'Fabric'
        if variant=='fabric':
            loader = 'Fabric API'
        scene = profiles[key]['art'] if key in profiles else scenes.get(key,'valley' if major==21 else 'meadow')
        label = version+' '+('Fabric' if variant=='geni' else 'Vanilla' if variant=='native' else title)
        if key in profiles:
            label = title
        if variant=='fabric':
            label = version+' Fabric API'
        items.append(dict(key=key,title=title,label=label,major=major,detail=f'{version}   ·   {loader}   ·   Java {major}',
                          art=scene,argv=None,info=descriptions['geni' if engine.is_geni(variant) else variant],kind='game',custom=key in profiles,geni=engine.is_geni(variant)))
    items.append(dict(key='soul',title='SoulFire',detail='Klient na komputer   ·   Flatpak',
                      art='portal',argv=FLATPAK+[SOUL],kind='soul',info='Otwiera klienta SoulFire. Serwer uruchamiasz osobno.'))
    if os.access(STUDIO,os.X_OK):
        items.append(dict(key='studio',title='SoulFire Studio',detail='Wersja lokalna   ·   Studio',
                          art='ember',argv=[str(STUDIO)],kind='soul',info='Lokalna wersja Studio korzysta z danych SoulFire.'))
    return items


def read_state():
    try:
        obj=json.loads((STATE/'settings.json').read_text())
        return obj if isinstance(obj,dict) else {}
    except (OSError,ValueError):
        return {}

def save(state):
    STATE.mkdir(parents=True,exist_ok=True,mode=0o700)
    with tempfile.NamedTemporaryFile('w',dir=STATE,delete=False) as f:
        json.dump(state,f)
    os.replace(f.name,STATE/'settings.json')

def plan(items, game, soul, action):
    choices={i['key']:i for i in items}
    if action not in ('game','soul','both') or game not in choices or choices[game]['kind']!='game' or soul not in ('soul','studio') or soul not in choices:
        raise ValueError('Invalid launch choice')
    keys={'game':[game],'soul':[soul],'both':[game,soul]}[action]
    return [(choices[k]['title'],choices[k]['argv']) for k in keys]

def emit(event):
    print(json.dumps(event), flush=True)


def report(progress):
    emit(dict(progress=progress))


class Session:
    def __init__(self, launcher=False):
        self.launcher = launcher
        self.identity = None
        self.expires = 0
        self.children = []
        self.games = {}
        self.exits = {}
        self.external = set()
        self.vault = vault.Vault(STATE)
        self.reference = ''

    def sessions(self, selected=None):
        # A game inherits the exclusive profile lock, even if its launcher exits.
        if selected and engine.is_geni(selected.split(':')[0]):
            self.external.add(selected)
        result={}
        for key,(proc,started) in list(self.games.items()):
            code=proc.poll()
            if code is None:
                result[key]=dict(seconds=int(time.monotonic()-started))
            else:
                del self.games[key]
                if code:
                    self.exits[key]=code
        for key in list(self.external):
            if key not in self.games:
                folder=engine.ROOT/'instances'/key.replace(':','-')
                if not folder.is_symlink():
                    try:
                        fd=os.open(folder/'.twinlaunch.lock',os.O_RDONLY|os.O_NOFOLLOW|os.O_NONBLOCK)
                        with os.fdopen(fd,'rb') as lock:
                            fcntl.flock(lock,fcntl.LOCK_SH|fcntl.LOCK_NB)
                    except BlockingIOError:
                        result[key]=dict(seconds=None)
                        self.exits.pop(key,None)
                        continue
                    except OSError:
                        pass
            self.external.discard(key)
        for key,code in self.exits.items():
            result[key]=dict(exit=code)
        return result

    def forget(self):
        self.identity = None
        self.expires = 0
        self.reference = ''

    def restore(self):
        report('Odnawiam sesję Microsoft…')
        try:
            self.reference, self.identity, self.expires = self.vault.renew()
        except (ValueError, KeyError, TypeError, IndexError, OSError, AttributeError):
            raise engine.LaunchError('Nie udało się odnowić sesji. Spróbuj ponownie.') from None

    def launch(self, commands, version, ram, variant):
        jobs = []
        self.children = [p for p in self.children if p.poll() is None]
        for title, argv in commands:
            if argv is None:
                if not self.identity and self.vault.reference():
                    self.restore()
                if not self.identity:
                    raise engine.LaunchError('Sesja wygasła. Zaloguj się ponownie kodem Microsoft.')
                game_identity = {k:v for k,v in self.identity.items() if k!='appearance'}
                proc = engine.start(version, ram, report, game_identity, variant)
                if proc:
                    key=variant+':'+version
                    self.games[key]=(proc,time.monotonic())
                    self.exits.pop(key,None)
                title += ' '+version
            else:
                try:
                    proc = subprocess.Popen(argv,stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL,
                                            stderr=subprocess.DEVNULL,start_new_session=True)
                except OSError:
                    proc = None
            if proc:
                self.children.append(proc)
            jobs.append((title,proc))
        if any(argv for _,argv in commands):
            time.sleep(1.6)
        return [{'title':title,'ok':bool(proc and proc.poll() in (None,0)),
                 'time':time.strftime('%d.%m.%Y  %H:%M:%S')} for title,proc in jobs]

    def run(self, args):
        if args==['sessions']:
            return dict(sessions=self.sessions())
        state = read_state()
        profiles = saved_profiles(state)
        items = catalog(profiles)
        games = {it['key']:it['title'] for it in items if it['kind']=='game'}
        action = args[0]
        keys = [it['key'] for it in items]
        game = migrate_key(state.get('game', 'geni:26.2'))
        if not isinstance(game,str) or game not in games:
            game = 'authme:26.2' if str(game).startswith('authme:') else 'native:1.21.11'
        # Legacy installations stay on disk. The desktop only offers the three
        # version slots and profiles created by the player.
        if self.launcher and not engine.is_geni(game.split(':')[0]):
            game = 'geni:'+game.split(':')[1]
        previous = migrate_key(state.get('previous'))
        if not isinstance(previous,str) or previous not in games or previous==game:
            previous = 'native:1.21.11' if game=='authme:26.2' else 'authme:26.2'
        original = game
        soul = 'studio' if state.get('soul')=='studio' and 'studio' in keys else 'soul'
        active = migrate_key(state.get('active')) if state.get('engineVersion')==3 else game
        if active not in (game,soul):
            active = game
        history = state.get('history',[])
        history = [job for job in history if isinstance(job,dict) and isinstance(job.get('title'),str)
                   and isinstance(job.get('time'),str)][:30] if isinstance(history,list) else []
        for item in history:
            if 'key' in item:
                item['key'] = migrate_key(item['key'])
            # Only rename built-in history entries. Custom profile names belong to the player.
            name, _, version = item['title'].rpartition(' ')
            if (version in engine.VERSIONS and name in ('crackfee','OneClient','Geni Launcher','Geni Client')
                    and item.get('key','geni:'+version)=='geni:'+version):
                item['title'] = 'borai '+version
        # On migration, keep the old global limit for every existing profile.
        default = state.get('ram',4)
        if default not in RAM_CHOICES:
            default = 4
        limits = state.get('memoryByProfile')
        if not isinstance(limits,dict):
            limits = {}
        limits = {migrate_key(key):value for key,value in limits.items()}
        limits = {key:limits[key] if limits.get(key) in RAM_CHOICES else default for key in games}
        ram = limits[game]
        client = state.get('client','')
        variant,version = game.split(':')
        message = ''
        error = False
        if self.expires <= account.now() or (self.reference and self.reference != self.vault.reference()):
            self.forget()
        if action=='video':
            import client as pack
            if len(args) not in (2,4) or args[1]!=game or not engine.is_geni(variant):
                raise engine.LaunchError('Wybierz bieżący profil borai.')
            folder = engine.instance(version,variant)
            if len(args)==4:
                with pack.locked(folder):
                    video = pack.video_options(version,folder,args[2:])
            else:
                video = pack.video_options(version,folder,[])
            return dict(game=game,video=video,choices=pack.VIDEO_CHOICES)
        if action in ('mods','mod-toggle','mod-import'):
            import mods
            if len(args)>1:
                game = args[1]
                if game not in games:
                    raise engine.LaunchError('Nieznany profil gry.')
                variant,version=game.split(':')
            if variant=='native':
                raise engine.LaunchError('Wybierz profil z Fabric, aby zobaczyć mody.')
            folder = engine.instance(version,variant)
            if (folder/'mods').is_symlink():
                raise engine.LaunchError('Sprawdź katalog modów.')
            (folder/'mods').mkdir(mode=0o700,exist_ok=True)
            managed = engine.is_geni(variant)
            if action!='mods':
                if not managed:
                    raise engine.LaunchError('Zmiana modów jest dostępna w profilach borai.')
                import client as pack
                with pack.locked(folder):
                    if action=='mod-toggle':
                        message = mods.toggle(folder,version,args[2])
                    else:
                        message = mods.add(folder,version,args[2])
            return dict(mods=mods.list_mods(folder,managed),folder=folder.as_uri(),game=game,message=message)
        choices=state.get('backgrounds')
        backgrounds={k:v for k,v in choices.items() if k in games and v in BACKGROUNDS} if isinstance(choices,dict) else {}
        if action=='background':
            if len(args)!=3 or args[1]!=game or not engine.is_geni(variant) or args[2] not in BACKGROUNDS:
                raise engine.LaunchError('Nieprawidłowe ustawienia profilu.')
            backgrounds[game]=args[2]
        elif action=='profile-create':
            import client as pack
            name,version,mode,ram,art = args[1:]
            name = profile_name(name,profiles)
            if version not in engine.VERSIONS or art not in ART or ram not in RAM_CHOICES or mode not in pack.PRESETS:
                raise engine.LaunchError('Nieprawidłowe ustawienia profilu.')
            variant = 'geni_'+secrets.token_hex(8)
            game = active = variant+':'+version
            instances = engine.ROOT/'instances'
            instances.mkdir(mode=0o700,parents=True,exist_ok=True)
            with tempfile.TemporaryDirectory(dir=instances) as stage:
                folder = Path(stage)/'profile'
                folder.mkdir(mode=0o700)
                pack.install(version,folder,report,minimal=mode=='compat')
                pack.graphics(version,folder,mode)
                folder.rename(instances/(variant+'-'+version))
            profiles[game] = dict(name=name,art=art)
            items = catalog(profiles)
            limits[game] = ram
            message = 'Utworzono profil '+name+'.'
        elif action in ('profile-rename','profile-remove'):
            target = args[1]
            if target not in profiles:
                raise engine.LaunchError('Nieznany profil gry.')
            if action=='profile-rename':
                profiles[target]['name'] = profile_name(args[2],profiles,target)
                message = 'Zapisano nazwę profilu.'
            else:
                target_variant,target_version = target.split(':')
                import client as pack
                with pack.locked(engine.instance(target_version,target_variant)):
                    del profiles[target]
                    limits.pop(target,None)
                    backgrounds.pop(target,None)
                    self.exits.pop(target,None)
                if game==target:
                    variant='geni'
                    game=active='geni:'+version
                    ram=limits[game]
                message = 'Usunięto profil z listy.'
            items = catalog(profiles)
        elif action=='graphics':
            import client as pack
            if not engine.is_geni(variant) or args[1] not in ('fast','balanced'):
                raise engine.LaunchError('Wybierz profil borai i tryb grafiki.')
            folder = engine.instance(version,variant)
            with pack.locked(folder):
                pack.graphics(version,folder,args[1])
            message = 'Zapisano ustawienia grafiki • '+pack.PRESETS[args[1]]
        elif action in ('choose','game','soul','both'):
            game,soul,active = args[1:4]
            if game not in keys or game not in games or soul not in ('soul','studio') or soul not in keys or active not in (game,soul):
                raise ValueError('Selection unavailable')
            variant,version = game.split(':')
            ram = limits[game]
            if action != 'choose':
                try:
                    jobs = self.launch(plan(items,game,soul,action),version,ram,variant)
                    error = any(not j['ok'] for j in jobs)
                    message = '   ·   '.join(j['title']+(' — wysłano polecenie startu' if j['ok'] else ' — błąd uruchamiania') for j in jobs)
                except engine.LaunchError as exc:
                    if isinstance(exc,engine.GameExited):
                        self.exits[game]=exc.code
                    error, message = True, str(exc)
                    jobs = [dict(title=next(i['title'] for i in items if i['key']==game)+' '+version,reason=message,ok=False,time=time.strftime('%d.%m.%Y  %H:%M:%S'))]
                for job in jobs:
                    job['key'] = soul if job['title'].startswith('SoulFire') else game
                history = (jobs+history)[:30]
        elif action == 'clear':
            history = []
        elif action == 'settings':
            choice, ram = args[1], int(args[2])
            if choice in engine.VERSIONS:
                choice = 'native:'+choice
            if choice not in games or ram not in RAM_CHOICES:
                raise engine.LaunchError('Nieprawidłowe ustawienia gry.')
            limits[choice] = ram
            game = choice
            if active != soul or game != original:
                active = game
            variant,version = game.split(':')
            message = f'Zapisano limit {ram} GB RAM dla profilu {games[game]} {version}.'
        elif action == 'verify':
            message = engine.start(version,ram,report,variant=variant)
        elif action == 'install-authme':
            if variant != 'authme':
                raise engine.LaunchError('Najpierw wybierz profil Adrenaline + Auth Me.')
            authme.install(engine.instance(version,variant),report)
            message = 'Zainstalowano i sprawdzono Auth Me 9.3.0 dla Fabric 26.2.'
        elif action == 'reload-appearance':
            if not self.identity:
                raise engine.LaunchError('Sesja wygasła. Zaloguj się ponownie kodem Microsoft.')
            profile = account.request(account.MC+'minecraft/profile',bearer=self.identity['auth_access_token'])
            if profile['id'].replace('-','').lower()!=self.identity['auth_uuid']:
                raise engine.LaunchError('Nie udało się odnowić sesji. Spróbuj ponownie.')
            self.identity['appearance'] = account.appearance(profile)
        elif action == 'refresh':
            try:
                self.restore()
            except engine.LaunchError as exc:
                error, message = True, str(exc)
                if self.reference != self.vault.reference() or self.expires <= account.now():
                    self.forget()
        elif action == 'login':
            if self.vault.reference():
                raise engine.LaunchError('Najpierw wyloguj zapamiętane konto.')
            remember = len(args)<3 or args[2] is True
            override = args[1].strip() if len(args)>1 else client
            client = account.application_id(override) if override else ''
            report('Pobieram jednorazowy kod od Microsoft…')
            self.identity, self.expires, token = account.login(client, emit, remember)
            message = 'Zalogowano jako '+self.identity['auth_player_name']
            if remember and token:
                try:
                    self.reference = self.vault.remember(self.identity['clientid'], token)
                except (vault.VaultError, OSError):
                    error = True
                    message += '. Nie zapisano konta. Sprawdź systemowy magazyn kluczy.'
            elif remember:
                message += '. Microsoft nie udostępnił automatycznego odnawiania.'
        elif action == 'logout':
            try:
                if self.vault.reference():
                    self.vault.remove()
                self.forget()
                message = 'Wylogowano z borai.'
            except (vault.VaultError,OSError):
                message = 'Nie usunięto konta. Odblokuj magazyn kluczy i ponownie kliknij Wyloguj.'
                error = True
        elif action != 'list':
            raise ValueError('Unknown action')
        if game != original and original in limits:
            previous = original
        result = dict(backgrounds=backgrounds,profiles=profiles,previous=previous,memoryByProfile=limits,game=game,soul=soul,active=active,history=history,engineVersion=3,
                      ram=ram,client=client,version=version)
        if action not in ('list','verify','install-authme','refresh','reload-appearance'):
            save(result)
        public = [{k:v for k,v in it.items() if k!='argv'} for it in items
                  if not self.launcher or it.get('geni')]
        for it in public:
            if it['kind']=='game':
                it['ram'] = limits[it['key']]
        folder = engine.instance(version,variant)
        installed = variant=='authme' and authme.verified(authme.location(folder))
        if action=='verify' and variant=='authme':
            message += '   ·   Sprawdzono Auth Me' if installed else '   ·   Zainstaluj Auth Me'
        return dict(result,sessions=self.sessions(game),items=public,message=message,error=error,authMeInstalled=installed,
                    remembered=bool(self.vault.reference()),
                    sessionSeconds=max(0,int(self.expires-account.now())) if self.identity else 0,
                    appearance=self.identity.get('appearance') if self.identity else None,
                    player=self.identity['auth_player_name'] if self.identity else '',
                    folder=folder.as_uri())


def dispatch(session, args):
    try:
        emit(session.run(args))
    except engine.LaunchError as exc:
        emit(dict(error=True,message=str(exc)))
    except (OSError,ValueError,KeyError,IndexError,TypeError,subprocess.SubprocessError) as exc:
        emit(dict(error=True,message=f'Nie udało się wykonać operacji ({type(exc).__name__}). Sprawdź pliki i spróbuj ponownie.'))


def main():
    os.umask(0o077)
    session = Session(launcher=sys.argv[1:] == ['serve'])
    if sys.argv[1:] == ['serve']:
        dispatch(session,['list'])
        for line in sys.stdin:
            dispatch(session,json.loads(line))
    else:
        dispatch(session,sys.argv[1:] or ['list'])


if __name__ == '__main__':
    main()
