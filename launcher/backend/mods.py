"""Read the displayed name and version without loading any mod code."""
import base64
import json
import struct
import os
from pathlib import Path
import re
import tempfile
import shutil
from urllib.parse import urlsplit, unquote

import client
from engine import LaunchError
import zlib
from zipfile import ZipFile, BadZipFile, ZIP_DEFLATED, ZIP_STORED


def list_mods(folder, managed=False):
    result = []
    for path in sorted((folder/'mods').iterdir(),key=lambda p:p.name.casefold()):
        if not (path.name.endswith('.jar') or managed and path.name.endswith('.jar.disabled')):
            continue
        if path.is_symlink() or not path.is_file() or path.name.startswith('.'):
            continue
        item = dict(file=path.name,name=path.stem,version='')
        if managed:
            item.update(enabled=path.suffix=='.jar',locked=path.name in client.CORE)
        try:
            with ZipFile(path) as jar:
                entry = jar.getinfo('fabric.mod.json')
                if entry.file_size <= 128*1024 and entry.compress_type in (ZIP_DEFLATED,ZIP_STORED):
                    metadata = json.loads(jar.read(entry))
                    if isinstance(metadata,dict):
                        name = metadata.get('name') or metadata.get('id')
                        version = metadata.get('version')
                        if isinstance(name,str) and name.strip():
                            item['name'] = name.strip()[:120]
                        if isinstance(version,str):
                            item['version'] = version[:80]
                        desc = metadata.get('description')
                        if isinstance(desc,str) and desc.strip():
                            item['description'] = desc.strip()[:360]
                        icon=metadata.get('icon')
                        if isinstance(icon,dict):
                            icon=next((icon[k] for k in ('64','128','32','256') if k in icon),None)
                        if isinstance(icon,str) and icon.lower().endswith('.png'):
                            image = jar.getinfo(icon)
                            if image.file_size <= 48*1024 and image.compress_type in (ZIP_DEFLATED,ZIP_STORED):
                                png=jar.read(image)
                                if (len(png)>24 and png.startswith(b'\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR')
                                        and max(struct.unpack('>II',png[16:24]))<=512):
                                    item['icon']='data:image/png;base64,'+base64.b64encode(png).decode('ascii')
        except (BadZipFile, zlib.error, OSError, ValueError, KeyError, RuntimeError, EOFError, RecursionError):
            # Non-Fabric and incomplete jars still appear under their filenames.
            pass
        result.append(item)
    return sorted(result,key=lambda it:it['name'].casefold())


def metadata(path):
    try:
        with ZipFile(path) as jar:
            info=jar.getinfo('fabric.mod.json')
            if info.file_size<=128*1024 and info.compress_type in (ZIP_DEFLATED,ZIP_STORED):
                data=json.loads(jar.read(info),strict=False)
                if (isinstance(data,dict) and isinstance(data.get('id'),str)
                        and re.fullmatch('[a-z][a-z0-9_-]{1,63}',data['id'])):
                    return data
    except (BadZipFile,zlib.error,OSError,ValueError,KeyError,RuntimeError,EOFError,RecursionError):
        pass
    return {}


def accepts(rule,version):
    """Check plain release ranges. Leave unrecognised Fabric predicates to the loader."""
    if isinstance(rule,list):
        return any(accepts(part,version) for part in rule)
    if not isinstance(rule,str):
        return True
    actual=tuple(map(int,version.split('.')))
    for part in rule.split():
        match=re.fullmatch(r'(>=|<=|>|<|=|~)?(\d+(?:\.\d+)*)(\.[x*])?',part)
        if not match:
            continue
        op,number,wild=match.groups()
        wanted=tuple(map(int,number.split('.')))
        value=actual[:len(wanted)] if wild else actual
        if op=='~':
            if actual<wanted or actual[:min(2,len(wanted))]!=wanted[:2]:
                return False
        elif not {'>':value>wanted,'<':value<wanted,'>=':value>=wanted,'<=':value<=wanted}.get(op,value==wanted):
            return False
    return True


def active_mods(folder):
    active={}
    for file in (folder/'mods').glob('*.jar'):
        if file.is_symlink() or file.name.startswith('.'):
            continue
        meta=metadata(file)
        if meta:
            active[meta['id']]=meta
    return active


def check_mod(version,data,active):
    if not data or data.get('environment')=='server':
        raise LaunchError('Wybierz kliencki mod Fabric z plikiem fabric.mod.json.')
    deps=data.get('depends',{})
    if not isinstance(deps,dict):
        raise LaunchError('Niepoprawny opis zależności moda.')
    if ident_rule := deps.get('fabricloader'):
        if not accepts(ident_rule,'0.20.1'):
            raise LaunchError(f'Mod wymaga Fabric Loader {ident_rule}. Ten profil ma wersję 0.20.1.')
    if not accepts(deps.get('minecraft'),version):
        raise LaunchError(f"Mod wymaga Minecraft {deps['minecraft']}. Wybrany profil ma wersję {version}.")
    ident=data['id']
    if ident=='appleskin' and 'modmenu' in active and 'cloth-config' not in active:
        raise LaunchError('Włącz Cloth Config przed AppleSkin.')
    if ident=='modmenu' and 'appleskin' in active and 'cloth-config' not in active:
        raise LaunchError('Włącz Cloth Config przed Mod Menu.')
    for other,meta in active.items():
        if other==ident:
            continue
        for a,b in ((data,other),(meta,ident)):
            breaks=a.get('breaks') or {}
            if not isinstance(breaks,dict):
                raise LaunchError('Niepoprawny opis zależności moda.')
            if breaks.get(b)=='*':
                raise LaunchError(f'Konflikt modów {ident} i {other}.')
    missing=[key for key in deps if key not in active and key not in ('minecraft','java','fabricloader','fabric')
             and not key.startswith('fabric-')]
    if missing and not data.get('jars'):
        raise LaunchError('Najpierw dodaj wymagane mody • '+', '.join(missing)[:170])


def import_paths(folder,version,uri):
    if not isinstance(uri,str):
        raise LaunchError('Wybierz lokalny plik JAR do 256 MB.')
    url=urlsplit(uri)
    source=Path(unquote(url.path))
    if (url.scheme!='file' or url.netloc not in ('','localhost') or not source.is_absolute()
            or source.suffix.lower()!='.jar' or source.name.startswith('.') or source.is_symlink()
            or not source.is_file() or source.stat().st_size>256*1024*1024):
        raise LaunchError('Wybierz lokalny plik JAR do 256 MB.')
    path=folder/'mods'/(source.stem+'.jar')
    if path.name in client.CORE or any(path.name==s['file'] for s in client.PACKS[version].values()):
        raise LaunchError('Ten plik należy do paczki borai.')
    if path.with_suffix('.jar.disabled').exists() or path.exists():
        raise LaunchError('Plik już istnieje w profilu.')
    return source,path


def add(folder,version,uris):
    if isinstance(uris,str):
        uris=[uris]
    if not isinstance(uris,list) or not uris:
        raise LaunchError('Wybierz lokalny plik JAR do 256 MB.')
    active=active_mods(folder)
    pending={}
    # Validate the staged copies together, so dependencies can arrive in any order.
    with tempfile.TemporaryDirectory(dir=folder/'mods') as work:
        for uri in uris:
            source,path=import_paths(folder,version,uri)
            temp=Path(work)/path.name
            if temp.exists():
                raise LaunchError('Plik już istnieje w profilu.')
            shutil.copyfile(source,temp)
            data=metadata(temp)
            if not data:
                raise LaunchError('Wybierz kliencki mod Fabric z plikiem fabric.mod.json.')
            ident=data['id']
            if ident in active:
                raise LaunchError(f'Mod {ident} jest już aktywny w tym profilu.')
            active[ident]=data
            pending[ident]=(temp,path)
        for ident in pending:
            check_mod(version,active[ident],active)
        linked=[]
        try:
            for temp,path in pending.values():
                os.link(temp,path)
                linked.append((temp,path))
        except OSError:
            for temp,path in linked:
                if path.exists() and path.samefile(temp):
                    path.unlink()
            raise
    if len(pending)>1:
        return f'Dodano mody ({len(pending)}) • zmiana przy następnym starcie.'
    return 'Dodano '+next(iter(pending))+' • zmiana przy następnym starcie.'


def toggle(folder,version,name):
    if (not name.endswith(('.jar','.jar.disabled')) or Path(name).name!=name
            or name.startswith('.') or name.removesuffix('.disabled') in client.CORE):
        raise LaunchError('Tego pliku nie można przełączyć.')
    mods=folder/'mods'
    path=mods/name
    if path.is_symlink() or not path.is_file():
        raise LaunchError('Nie znaleziono moda. Odśwież listę.')
    enable=path.suffix=='.disabled'
    target=mods/(name[:-9] if enable else name+'.disabled')
    if target.exists() or target.is_symlink():
        raise LaunchError('W folderze są dwie kopie moda.')
    if enable:
        data=metadata(path)
        active=active_mods(folder)
        if data and data['id'] in active:
            raise LaunchError(f"Mod {data['id']} jest już aktywny w tym profilu.")
        check_mod(version,data,active)
    else:
        ident=metadata(path).get('id')
        if ident=='cloth-config' and all((mods/client.PACKS[version][key]['file']).is_file()
                                        for key in ('modmenu','appleskin')):
            raise LaunchError('Najpierw wyłącz AppleSkin lub Mod Menu.')
        for other in mods.glob('*.jar'):
            if other!=path and not other.is_symlink() and ident in (metadata(other).get('depends') or {}):
                raise LaunchError('Najpierw wyłącz '+other.name+'.')
    path.rename(target)
    return 'Włączono mod.' if enable else 'Wyłączono mod.'
