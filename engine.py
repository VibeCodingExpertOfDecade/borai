"""borai Java Edition engine for Linux x86_64."""
import re
import functools
import hashlib
import json
import os
from pathlib import Path
import shutil
import stat
from string import Template
import subprocess
import tempfile
import urllib.parse
import urllib.request

ROOT = Path.home()/'.local/share/BoraiRelease'
SEED = ROOT/'cache'
# Java major, Mojang version manifest digest, local cache filename and serialized digest.
VERSIONS = {
    '1.21.11': (21, '4d5135cf09ae5cffc9af649d7a5ab24934ebca7b',
                '17e3832a9d1db708113a6e2b70a1080300be9c87', 'dee45b550750646de8180a8666dc0d7035200f89'),
    '26.1.2': (25, 'b3013c0ca7ee49df3f76426290d178dab9bfd01e', None, None),
    '26.2': (25, 'fee09fdb5a5345b3299abdf8c3bf3510ecbb145a',
             '04de57e39070c687cd2258e9f1ad188f93dff003', 'e079f02ea601539a1bc7110ef3d94bb5fbf2b785'),
}
HOSTS = {'piston-meta.mojang.com','piston-data.mojang.com',
         'libraries.minecraft.net','resources.download.minecraft.net',
         'maven.fabricmc.net','cdn.modrinth.com'}

PROFILES = {
    'native:1.21.11': 'Minecraft',
    'native:26.2': 'Minecraft',
    'fabric:1.21.11': 'Fabric',
    'fabric:26.2': 'Fabric',
    'adrenaline:26.2': 'Adrenaline',
    'authme:26.2': 'Adrenaline + Auth Me',
    'geni:26.2': 'borai',
    'geni:26.1.2': 'borai',
    'geni:1.21.11': 'borai',
}
FABRIC_MAIN = 'net.fabricmc.loader.impl.launch.knot.KnotClient'



class LaunchError(Exception):
    pass


class GameExited(LaunchError):
    def __init__(self, folder, code):
        super().__init__(f'Minecraft zakończył działanie. Sprawdź instances/{folder.name}/logs/latest.log.')
        self.code = code


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def matches(path, hashes, size=None):
    try:
        info = path.lstat()
        if not stat.S_ISREG(info.st_mode) or (size is not None and info.st_size != size):
            return False
        with path.open('rb') as stream:
            return hashlib.file_digest(stream, 'sha1').hexdigest() in hashes
    except FileNotFoundError:
        return False


def install(relative, spec, seed=None, local_hash=None):
    relative = Path(relative)
    if relative.is_absolute() or '..' in relative.parts:
        raise LaunchError('Nieprawidłowa ścieżka w pliku wersji.')
    target = ROOT/relative
    source = SEED/(seed or relative)
    size = spec.get('size')
    hashes = {spec['sha1'], local_hash}
    if matches(target, hashes, size):
        return target
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as out:
        temp = Path(out.name)
    try:
        if source.is_file():
            shutil.copyfile(source, temp)
        if not matches(temp, hashes, size):
            url = spec['url']
            parsed = urllib.parse.urlsplit(url)
            if parsed.scheme != 'https' or parsed.netloc not in HOSTS:
                raise LaunchError('Nierozpoznany serwer plików gry.')
            try:
                with urllib.request.build_opener(NoRedirect).open(url, timeout=25) as response, temp.open('wb') as out:
                    remaining = (size or 4*1024*1024) + 1
                    while remaining:
                        block = response.read(min(remaining, 256*1024))
                        if not block:
                            break
                        remaining -= len(block)
                        out.write(block)
            except OSError as exc:
                raise LaunchError(f'Nie udało się pobrać {target.name}. Sprawdź połączenie i spróbuj ponownie.') from exc
            if not matches(temp, {spec['sha1']}, size):
                raise LaunchError(f'Nieprawidłowa suma kontrolna pliku {target.name}.')
        os.replace(temp, target)
    finally:
        temp.unlink(missing_ok=True)
    return target


def allowed(rules):
    result = not rules
    for rule in rules or []:
        system = rule.get('os') or {}
        if system.get('name') not in (None, 'linux') or system.get('arch') not in (None, 'amd64', 'x86_64'):
            continue
        if any((rule.get('features') or {}).values()):
            continue
        result = rule['action'] == 'allow'
    return result


def expand(entries, values):
    args = []
    for entry in entries:
        if isinstance(entry, dict):
            if not allowed(entry.get('rules')):
                continue
            entry = entry['value']
        for token in entry if isinstance(entry, list) else [entry]:
            args.append(Template(token).substitute(values))
    return args


@functools.lru_cache
def system_libs():
    paths = ['/run/opengl-driver/lib']
    names = set(('libz.so.1 libstdc++.so.6 libgcc_s.so.1 libXcursor.so.1 libXtst.so.6 libXi.so.6 libX11.so.6 '
                 'libXrandr.so.2 libXext.so.6 libXxf86vm.so.1 libXrender.so.1 libXinerama.so.1 '
                 'libGL.so.1 libEGL.so.1 libvulkan.so.1 libwayland-client.so.0 libxkbcommon.so.0 libpulse.so.0 '
                 'libflite.so libopenal.so.1 libasound.so.2 libudev.so.1 libfontconfig.so.1 libfreetype.so.6 '
                 'libwayland-cursor.so.0 libwayland-egl.so.1 libdecor-0.so.0 libXfixes.so.3').split())
    for directory in sorted(Path('/nix/store').glob('*/lib')):
        try:
            found = names.intersection(os.listdir(directory))
            if found:
                with (directory/min(found)).open('rb') as lib:
                    if lib.read(5) == b'\x7fELF\x02':
                        paths.append(str(directory))
                        names -= found
        except OSError:
            continue
    return paths


def java(major):
    env = os.environ.copy()
    for key in ('JAVA_TOOL_OPTIONS', 'JDK_JAVA_OPTIONS', '_JAVA_OPTIONS', 'CLASSPATH'):
        env.pop(key, None)
    paths = system_libs() if Path('/etc/NIXOS').exists() or Path('/nix/store').exists() else []
    candidates = sorted(Path('/nix/store').glob(f'*-openjdk-{major}.*/bin/java'))
    if env.get('JAVA_HOME'):
        candidates.insert(0, Path(env['JAVA_HOME'])/'bin/java')
    if shutil.which('java'):
        candidates.append(Path(shutil.which('java')))
    for binary in candidates:
        release = binary.resolve().parents[1]/'release'
        if release.is_file() and f'JAVA_VERSION="{major}.' in release.read_text() and os.access(binary, os.X_OK):
            cmd = [str(binary)]
            break
    else:
        runtime = ROOT/'runtime'/str(major)
        if not (runtime/'bin/java').is_file():
            raise LaunchError(f'Zainstaluj Javę {major} i ustaw JAVA_HOME.')
        cmd = [str(runtime/'bin/java')]
        loaders = sorted(Path('/nix/store').glob('*-glibc-*/lib/ld-linux-x86-64.so.2'))
        if loaders and Path('/etc/NIXOS').exists():
            search = [str(runtime/'lib'), str(runtime/'lib/server'), *paths]
            cmd = [str(loaders[-1]), '--library-path', ':'.join(search), *cmd]
    if paths:
        env['LD_LIBRARY_PATH'] = ':'.join(paths)
    return cmd, env


def is_geni(variant):
    return bool(re.fullmatch(r'geni(?:_[a-f0-9]{16})?',variant))


def instance(version, variant='native'):
    if f'{variant}:{version}' not in PROFILES and not (is_geni(variant) and version in VERSIONS):
        raise LaunchError('Nieobsługiwany profil.')
    name = version if variant=='native' else f'{variant}-{version}'
    path = ROOT/'instances'/name
    if path.is_symlink():
        raise LaunchError("Sprawdź katalog profilu.")
    path.mkdir(mode=0o700,parents=True,exist_ok=True)
    return path


def install_geni(version,folder):
    import client
    if version not in client.PACKS:
        raise LaunchError('Brak wydania borai dla tej wersji.')
    source=Path(__file__).parent/'ingame/dist'/('geni-'+version+'.jar')
    target=folder/'mods/geni-launcher.jar'
    if target.parent.is_symlink() or target.is_symlink() or not source.is_file():
        raise LaunchError('Sprawdź pliki moda borai.')
    if target.is_file() and target.stat().st_size==source.stat().st_size and target.read_bytes()==source.read_bytes():
        return
    client.write(target,source.read_bytes())


def fabric_setup(version, variant, report):
    manifest = json.loads(Path(__file__).with_name('fabric.json').read_text())
    folder = instance(version,variant)
    report('Sprawdzam Fabric Loader 0.20.1…')
    libs = [*manifest['common'], manifest['mapping'][version]]
    cp = [install(spec['path'], spec) for spec in libs]
    if is_geni(variant):
        import client
        client.install(version,folder,report)
        return cp
    for mod in manifest['packs'][version]:
        if variant == 'fabric' and mod['id'] != 'fabric-api':
            continue
        if variant == 'authme' and mod['id'] == 'ias':
            continue
        relative = folder.relative_to(ROOT)/mod['path']
        install(relative, mod, seed=mod['path'])
    return cp


def prepare(version, report, variant='native'):
    folder = instance(version,variant)
    major, digest, key, cached = VERSIONS[version]
    report(f'Przygotowuję Javę {major} i Minecraft {version}…')
    manifest = install(f'versions/{version}/{version}.json', {
        'sha1':digest, 'url':f'https://piston-meta.mojang.com/v1/packages/{digest}/{version}.json'
    }, f'minecraft_cache/piston_meta_{key}.json' if key else None, cached)
    meta = json.loads(manifest.read_bytes())
    if meta['id'] != version or meta['javaVersion']['majorVersion'] != major:
        raise LaunchError('Niezgodne wersje gry i Javy.')
    cmd, env = java(major)
    client = install(f'versions/{version}/{version}.jar',meta['downloads']['client'])
    cp = []
    if variant != 'native':
        cp = fabric_setup(version,variant,report)
        meta['mainClass'] = FABRIC_MAIN
    for lib in meta['libraries']:
        if allowed(lib.get('rules')):
            spec = lib['downloads']['artifact']
            cp.append(install(Path('libraries')/spec['path'],spec))
    cp.append(client)
    log = meta['logging']['client']
    config = install(Path('assets/log_configs')/log['file']['id'],log['file'])
    index = meta['assetIndex']
    assets = install('assets/indexes/'+index['id']+'.json',index)
    objects = {o['hash']:o['size'] for o in json.loads(assets.read_bytes())['objects'].values()}
    for n,(h,size) in enumerate(objects.items()):
        if n % 500 == 0:
            report(f'Sprawdzam zasoby   {n:,} / {len(objects):,}')
        suffix = h[:2]+'/'+h
        install('assets/objects/'+suffix,dict(size=size,sha1=h,url='https://resources.download.minecraft.net/'+suffix))
    natives = folder/'natives'
    for name in ('java','jna','lwjgl','netty'):
        (natives/name).mkdir(parents=True,exist_ok=True)
    values = dict(natives_directory=natives, launcher_name='borai', launcher_version='3.0',
                  classpath=os.pathsep.join(map(str,cp)), version_name=version, game_directory=folder,
                  assets_root=ROOT/'assets', assets_index_name=index['id'], version_type='release')
    jvm = expand(meta['arguments']['jvm'],values)
    if is_geni(variant) and version=='1.21.11':
        import client as pack
        # The downlevel Java 8 build inside this ViaFabric release fails in TagType
        # on Java 21. Give Fabric the native ViaVersion JAR only when ViaFabric is on.
        if (folder/'mods'/pack.PACKS[version]['viafabric']['file']).is_file():
            manifest=json.loads(Path(__file__).with_name('fabric.json').read_text())
            via=next(mod for mod in manifest['packs']['26.2'] if mod['id']=='viaversion')
            jar=install(Path('libraries/borai')/Path(via['path']).name,via,seed=via['path'])
            jvm.append('-Dfabric.addMods='+str(jar))
    jvm.append(Template(log['argument']).substitute(path=config))
    return cmd, env, folder, jvm, meta, values, len(objects)


def menu_effects():
    """Pass only the launcher's menu controls to the bundled client."""
    state = Path(os.environ.get('XDG_STATE_HOME') or Path.home()/'.local/state')
    prefs = state/'quickshell/borai-release-menu.ini'
    try:
        lines = prefs.read_text(encoding='utf-8').splitlines()
    except (OSError, UnicodeError):
        return []
    flags = {}
    for line in lines:
        key, _, value = line.partition('=')
        if ((key in ('mist','specks','pulse','gameSounds') and value in ('true','false')) or
                (key=='waterSpeed' and value in ('0','1','2','3'))):
            flags[key] = value
    return [f'-Dborai.{key}={value}' for key,value in flags.items()]


def start(version, ram, report, account=None, variant="native"):
    """No account means JVM validation only. Never enter main() without a session."""
    if ram not in (2,4,6,8,12,16):
        raise LaunchError('Wybierz dostępny limit pamięci.')
    folder = instance(version,variant)
    import client
    with client.locked(folder) as lock:
        if is_geni(variant) and account and not (folder/'options.txt').exists():
            client.graphics(version,folder,'fast')
        cmd, env, folder, jvm, meta, values, count = prepare(version,report,variant)
        major = VERSIONS[version][0]
        options = [f'-Xmx{ram}G','-Xms512M','-XX:+UseG1GC',*jvm]
        if is_geni(variant):
            options.extend(menu_effects())
        if not account:
            report(f'Sprawdzam Javę {major} z klientem Minecraft…')
            result = subprocess.run(cmd+options+['--dry-run',meta['mainClass']],cwd=folder,
                                    env=env,capture_output=True,timeout=30)
            if result.returncode:
                raise LaunchError('Błąd podczas sprawdzania Javy. '+result.stderr.decode(errors='replace')[:240])
            name = PROFILES.get(variant+':'+version,'borai')
            return f'{name} {version}   ·   Java {major}   ·   Sprawdzono zasoby ({count})'
        if variant == 'authme':
            import authme
            authme.install(folder, report)
        report('Uruchamiam Minecraft '+version+'…')
        values.update(account)
        args = options+[meta['mainClass']]+expand(meta['arguments']['game'],values)
        # An unnamed argfile keeps credentials out of argv and launcher logs.
        with tempfile.TemporaryFile('w+', dir=folder) as argfile:
            for arg in args:
                argfile.write(json.dumps(arg,ensure_ascii=False)+'\n')
            argfile.seek(0)
            proc = subprocess.Popen(cmd+[f'@/proc/self/fd/{argfile.fileno()}'],env=env,cwd=folder,
                    pass_fds=(argfile.fileno(),lock.fileno()),stdin=subprocess.DEVNULL,
                    stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,start_new_session=True)
        try:
            code=proc.wait(timeout=2)
        except subprocess.TimeoutExpired:
            return proc
        raise GameExited(folder,code)


if __name__ == '__main__':
    os.umask(0o077)
    for key in PROFILES:
        variant,version = key.split(':')
        print(start(version,4,print,variant=variant))
