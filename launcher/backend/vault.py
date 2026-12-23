"""One Microsoft refresh token per borai installation, held by Secret Service."""
from contextlib import contextmanager
import fcntl
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import uuid

import account
from engine import LaunchError


class VaultError(LaunchError):
    pass


def _tool():
    # Resolve from the system or immutable Nix store, never from a game directory.
    for binary in (Path('/run/current-system/sw/bin/secret-tool'), Path('/usr/bin/secret-tool'),
                   *Path('/nix/store').glob('*-libsecret-*/bin/secret-tool')):
        if os.access(binary, os.X_OK):
            return str(binary)
    raise VaultError('Brak narzędzia secret-tool. Zainstaluj libsecret, aby zapamiętać konto.')


def _secret(action, reference, value=None):
    command = [_tool(), action]
    if action == 'store':
        command.append('--label=borai — Microsoft / Minecraft Java')
    command.extend(['application', 'TwinLaunch', 'session', reference])
    try:
        # Keep credentials off the command line and away from launch logs.
        result = subprocess.run(command, input=value or b'', capture_output=True, timeout=15)
    except (OSError, subprocess.SubprocessError):
        raise VaultError('Nie można połączyć się z systemowym magazynem kluczy.') from None
    if result.returncode == 1 and not result.stderr and action in ('lookup','clear'):
        return None
    if result.returncode:
        raise VaultError('Odblokuj systemowy magazyn kluczy i spróbuj ponownie.')
    return result.stdout


class Vault:
    def __init__(self, state):
        self.state = state
        self.marker = state/'account.ref'

    @contextmanager
    def locked(self):
        # Serialize rotation and sign-out, including across multiple launcher windows.
        self.state.mkdir(mode=0o700,parents=True,exist_ok=True)
        with (self.state/'account.lock').open('a') as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            yield

    def reference(self):
        try:
            ref = self.marker.read_text().strip()
        except FileNotFoundError:
            return ''
        return ref if re.fullmatch('[0-9a-f]{32}',ref) else ''

    def remember(self, client, token):
        with self.locked():
            if self.reference():
                raise VaultError('Konto zapisano już w innym oknie. Odśwież profile.')
            ref = uuid.uuid4().hex
            with tempfile.NamedTemporaryFile('w',dir=self.state,delete=False) as out:
                out.write(ref)
            try:
                self._put(ref,client,token)
                try:
                    os.replace(out.name,self.marker)
                except OSError:
                    _secret('clear',ref)
                    raise
            finally:
                Path(out.name).unlink(missing_ok=True)
            return ref

    def _put(self, ref, client, token):
        data = json.dumps(dict(client=client,refresh=token)).encode()
        _secret('store',ref,data)

    def _delete(self, ref):
        # A locked collection may hide entries from a clear-only search.
        if _secret('lookup',ref) is not None:
            _secret('clear',ref)
            if _secret('lookup',ref) is not None:
                raise VaultError('Nie udało się usunąć zapisanego konta.')
        self.marker.unlink(missing_ok=True)

    def remove(self):
        with self.locked():
            ref = self.reference()
            if ref:
                self._delete(ref)

    def renew(self):
        with self.locked():
            ref = self.reference()
            if not ref:
                raise VaultError('Zaloguj się kodem Microsoft.')
            data = _secret('lookup',ref)
            if data is None:
                self.marker.unlink(missing_ok=True)
                raise VaultError('Brak zapisanego konta. Zaloguj się ponownie kodem.')
            try:
                saved = json.loads(data)
                client = account.application_id(saved['client'])
                token = saved['refresh']
                if not isinstance(token,str) or not token:
                    raise ValueError()
            except (TypeError, KeyError, ValueError, LaunchError):
                raise VaultError('Nieprawidłowy wpis w magazynie kluczy. Usuń konto i zaloguj się ponownie.') from None
            try:
                updated = account.renew(client,token)
            except account.SignInRequired:
                self._delete(ref)
                raise
            # Rotate immediately, even if Xbox or Minecraft subsequently goes offline.
            rotated = updated.get('refresh_token')
            if rotated and rotated != token:
                self._put(ref,client,rotated)
        identity, expires = account.minecraft(client, updated['access_token'])
        if ref != self.reference():
            raise VaultError('Konto zmieniono w innym oknie.')
        return ref,identity,expires
