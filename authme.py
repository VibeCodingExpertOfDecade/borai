"""Install axieum's Auth Me for the standalone borai Fabric instance."""
import hashlib
import io
import json
import os
from pathlib import Path
import tempfile
import urllib.request
from zipfile import BadZipFile, ZipFile

from engine import LaunchError, NoRedirect

PROJECT = 'yjgIrBjZ'
VERSION = '9.3.0+26.2'
API = f'https://api.modrinth.com/v2/project/{PROJECT}/version?loaders=%5B%22fabric%22%5D&game_versions=%5B%2226.2%22%5D'
MAX_SIZE = 24 * 1024 * 1024


def fetch(url, limit):
    request = urllib.request.Request(url,headers={'User-Agent':'borai/3.0 (local Fabric installer)'})
    with urllib.request.build_opener(NoRedirect).open(request,timeout=20) as response:
        blob = response.read(limit+1)
    if len(blob)>limit:
        raise LaunchError('Nieprawidłowy rozmiar pliku Auth Me.')
    return blob


def release():
    for item in json.loads(fetch(API, 1024*1024)):
        if (item['project_id'] != PROJECT or item['version_number'].removeprefix('v') != VERSION
                or item['version_type'] != 'release' or 'fabric' not in item['loaders']
                or '26.2' not in item['game_versions']):
            continue
        for file in item['files']:
            if (file['primary'] and file['filename'].endswith('.jar')
                    and file['url'].startswith(f'https://cdn.modrinth.com/data/{PROJECT}/versions/')
                    and 0 < file['size'] <= MAX_SIZE):
                return file
    raise LaunchError('Brak Auth Me 9.3.0 dla Fabric 26.2 w Modrinth.')


def write_atomic(path, blob):
    with tempfile.NamedTemporaryFile(dir=path.parent,delete=False) as out:
        temp = Path(out.name)
        try:
            out.write(blob)
            out.close()
            os.replace(temp,path)
        finally:
            temp.unlink(missing_ok=True)


def verified(path):
    checksum = path.with_suffix('.sha512')
    try:
        if path.is_file() and checksum.is_file() and path.stat().st_size <= MAX_SIZE:
            return hashlib.sha512(path.read_bytes()).hexdigest() == checksum.read_text().strip()
    except (OSError, UnicodeError):
        pass
    return False


def ensure(path, report):
    checksum = path.with_suffix('.sha512')
    try:
        if verified(path):
            return
        report('Pobieram Auth Me 9.3.0 dla Fabric 26.2 z Modrinth…')
        spec = release()
        jar = fetch(spec['url'], spec['size'])
        digest = hashlib.sha512(jar).hexdigest()
        if len(jar) != spec['size'] or digest != spec['hashes']['sha512']:
            raise LaunchError('Nieprawidłowa suma kontrolna Auth Me. Spróbuj ponownie.')
        with ZipFile(io.BytesIO(jar)) as archive:
            if archive.getinfo('fabric.mod.json').file_size > 128*1024:
                raise LaunchError('Nieprawidłowe metadane Auth Me.')
            mod = json.loads(archive.read('fabric.mod.json'))
            if mod['id'] != 'authme' or mod['version'] != VERSION:
                raise LaunchError('Nieprawidłowy mod lub wersja Auth Me.')
        path.parent.mkdir(parents=True,exist_ok=True,mode=0o700)
        write_atomic(path,jar)
        write_atomic(checksum,digest.encode('ascii'))
        report('Sprawdzono Auth Me.')
    except OSError as exc:
        raise LaunchError('Nie udało się pobrać lub zapisać Auth Me. Sprawdź połączenie i miejsce na dysku.') from exc
    except (ValueError,TypeError,KeyError,AttributeError,BadZipFile) as exc:
        raise LaunchError('Błędne metadane Auth Me z Modrinth. Przerwano instalację.') from exc


def location(folder):
    return folder/'mods'/f'authme-fabric-{VERSION}.jar'


def install(folder, report):
    ensure(location(folder), report)
