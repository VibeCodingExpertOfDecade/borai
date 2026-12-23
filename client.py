"""Independent, pinned borai Fabric components and per-instance graphics presets."""
from contextlib import contextmanager
import fcntl
import hashlib
import json
import os
from pathlib import Path
import tempfile
import urllib.request

import engine
from engine import LaunchError

PACKS = json.loads(Path(__file__).with_name('geni.json').read_text())
PRESETS = {'fast': 'Maks. FPS', 'balanced': 'Balans', 'compat': 'Zgodność'}
DATA_VERSION = {'1.21.11':4671, '26.1.2':4790, '26.2':4903}
CORE = {'geni-launcher.jar', *(mods['fabric-api']['file'] for mods in PACKS.values())}


def write(path, data):
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as out:
        temp = Path(out.name)
        try:
            out.write(data)
            out.close()
            os.replace(temp, path)
        finally:
            temp.unlink(missing_ok=True)


@contextmanager
def locked(folder):
    with (folder/'.twinlaunch.lock').open('a') as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise LaunchError('Ten profil jest już uruchomiony.') from None
        yield lock


def valid(path, spec):
    if path.is_symlink() or not path.is_file() or path.stat().st_size != spec['size']:
        return False
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha512').hexdigest() == spec['sha512']


def has_via(directory, managed=None):
    """Respect installed replacements and explicit .disabled choices."""
    from mods import metadata
    for path in directory.glob('*.jar*'):
        if path.name==managed or path.is_symlink() or not path.is_file():
            continue
        if path.name.endswith(('.jar','.jar.disabled')) and metadata(path).get('id') in ('viafabric','viafabricplus'):
            return True
    return False


def via_download(spec):
    """Use Modrinth's filename for the pinned legacy build. Verify bytes against geni.json."""
    release=spec['modrinth_version']
    request=urllib.request.Request('https://api.modrinth.com/v2/version/'+release,
                                  headers={'User-Agent':'borai/2.12 (Minecraft launcher)'})
    try:
        with urllib.request.build_opener(engine.NoRedirect).open(request,timeout=8) as response:
            metadata=json.loads(response.read(256*1024))
        item=next(f for f in metadata['files'] if f['primary'])
        if (metadata['id']==release and metadata['project_id']=='YlKdE5VK'
                and item['hashes']['sha512']==spec['sha512']
                and item['url'].startswith(f'https://cdn.modrinth.com/data/YlKdE5VK/versions/{release}/')):
            return item['url']
    except (OSError,ValueError,TypeError,KeyError,AttributeError,StopIteration):
        pass
    raise LaunchError('Nie udało się potwierdzić wydania ViaFabric.')


def install(version, folder, report, minimal=False):
    report('Sprawdzam mody borai…')
    mods = folder/'mods'
    if mods.is_symlink():
        raise LaunchError('Sprawdź katalog modów borai.')
    mods.mkdir(exist_ok=True)
    for ident, spec in PACKS[version].items():
        name = spec['file']
        if Path(name).name != name or not name.endswith('.jar'):
            raise LaunchError('Nieprawidłowa ścieżka moda borai.')
        path = mods/name
        off = mods/(name+'.disabled')
        if path.is_symlink() or off.is_symlink() or (off.exists() and path.exists()):
            raise LaunchError('Sprawdź pliki moda '+name)
        if ident=='viafabric' and not path.exists() and not off.exists() and has_via(mods,name):
            continue
        if ident != 'fabric-api' and (off.exists() or (minimal and not path.exists())):
            path = off
        if valid(path,spec):
            continue
        cache = engine.SEED/'mods'/name if ident=='viafabric' else engine.SEED/'geni'/version/name
        if valid(cache,spec):
            data = cache.read_bytes()
        else:
            url = via_download(spec) if 'modrinth_version' in spec else spec['url']
            if not url.startswith('https://cdn.modrinth.com/data/'):
                raise LaunchError('Nieznany adres moda borai.')
            report('Pobieram '+name+'…')
            try:
                with urllib.request.build_opener(engine.NoRedirect).open(url,timeout=30) as response:
                    data = response.read(spec['size']+1)
            except OSError as exc:
                raise LaunchError('Nie udało się pobrać '+name+'. Sprawdź połączenie.') from exc
        if len(data)!=spec['size'] or hashlib.sha512(data).hexdigest()!=spec['sha512']:
            raise LaunchError('Błąd sumy SHA-512 pliku '+name)
        write(path,data)
    engine.install_geni(version,folder)


VIDEO_CHOICES = {
    'renderDistance': list(map(str, range(2,33))),
    'simulationDistance': list(map(str, range(5,33))),
    'maxFps': list(map(str, range(10,261,10))),
    'particles': ['0','1','2'],
    'mipmapLevels': list(map(str, range(5))),
    'biomeBlendRadius': list(map(str, range(8))),
    'entityDistanceScaling': [str(n/4) for n in range(2,21)],
    'enableVsync': ['false','true'],
    'entityShadows': ['false','true'],
    'ao': ['false','true'],
}


def read_options(version, path, original=None):
    if path.is_symlink() or (path.exists() and not path.is_file()):
        raise LaunchError('Sprawdź plik options.txt.')
    if path.exists():
        original = path.read_text()
    options = dict(version=str(DATA_VERSION[version]),lang='pl_pl')
    for line in (original or '').splitlines():
        key,sep,value = line.partition(':')
        if sep:
            options[key]=value
    return options


def apply_preset(options, preset):
    fast = preset == 'fast'
    options.update(graphicsPreset='"custom"',enableVsync='false',maxFps='260',
        renderDistance='8' if fast else '12',simulationDistance='5' if fast else '8',
        particles='2' if fast else '1',entityShadows='false',renderClouds='"false"',
        biomeBlendRadius='0' if fast else '2',entityDistanceScaling='0.75' if fast else '1.0',
        ao='false' if fast else 'true',mipmapLevels='2' if fast else '4',
        chunkSectionFadeInTime='0.0' if fast else '0.5',improvedTransparency='false',
        weatherRadius='3' if fast else '8',cutoutLeaves='false' if fast else 'true',
        prioritizeChunkUpdates='0' if fast else '1',inactivityFpsLimit='"afk"',
        menuBackgroundBlurriness='0' if fast else '3')


def save_options(path, options):
    backup = path.with_name('options.before-geni.txt')
    if path.exists() and not backup.exists():
        write(backup,path.read_bytes())
    write(path,''.join(f'{key}:{value}\n' for key,value in options.items()).encode())


def graphics(version,folder,preset,original=None):
    if preset not in PRESETS:
        raise LaunchError('Wybierz tryb wydajności.')
    path = folder/'options.txt'
    options = read_options(version,path,original)
    apply_preset(options,preset)
    save_options(path,options)


def video_options(version,folder,change):
    path = folder/'options.txt'
    options = read_options(version,path)
    if not path.exists():
        # Match the first launch, without creating files just for opening the tab.
        apply_preset(options,'fast')
    if change:
        if len(change)!=2 or change[1] not in VIDEO_CHOICES.get(change[0],()):
            raise LaunchError('Nieprawidłowa opcja grafiki.')
        options['graphicsPreset']='"custom"'
        options[change[0]]=change[1]
        save_options(path,options)
    return {name:options.get(name,'') for name in VIDEO_CHOICES}
