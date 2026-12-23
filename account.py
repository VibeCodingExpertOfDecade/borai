"""Microsoft device sign-in. Device authorization and refresh both verify the Minecraft profile."""
import json
import re
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid

from engine import LaunchError, NoRedirect

OAUTH = 'https://login.microsoftonline.com/consumers/oauth2/v2.0/'
MC = 'https://api.minecraftservices.com/'
# Public application for integrations documented by GongSunFangYun/mcauth3.
# https://github.com/GongSunFangYun/mcauth3/blob/151ebf185241d8a93d02a8c8d027627e04f7adf2/src/mcauth3/mcauth3.py
PUBLIC_CLIENT = '4a07b708-b86d-4365-a55f-f4f23ecb85ab'
VERIFY_DEFAULT = 'https://www.microsoft.com/devicelogin'
VERIFY_PAGES = {f'https://{host}/{path}' for host in ('www.microsoft.com','microsoft.com')
                for path in ('link','devicelogin')} | {'https://aka.ms/devicelogin'}



class SignInRequired(LaunchError):
    """The authorization can no longer be refreshed without user interaction."""


def now():
    # Count laptop suspend time towards session expiry on Linux.
    return time.clock_gettime(time.CLOCK_BOOTTIME)


def application_id(value):
    try:
        return str(uuid.UUID(value.strip()))
    except (ValueError, AttributeError):
        raise LaunchError('Nieprawidłowy identyfikator aplikacji. Wybierz mcauth3 lub podaj własny UUID.') from None


def request(url, data=None, *, form=False, bearer=None):
    refreshing = url == OAUTH+'token' and isinstance(data,dict) and data.get('grant_type')=='refresh_token'
    headers = {'Accept':'application/json', 'User-Agent':'borai/3.0'}
    if bearer:
        headers['Authorization'] = 'Bearer '+bearer
    if data is not None:
        headers['Content-Type'] = 'application/x-www-form-urlencoded' if form else 'application/json'
        data = (urllib.parse.urlencode(data) if form else json.dumps(data)).encode()
    req = urllib.request.Request(url, data=data, headers=headers)
    try:
        with urllib.request.build_opener(NoRedirect).open(req, timeout=20) as res:
            return json.load(res)
    except urllib.error.HTTPError as error:
        if url == OAUTH+'token' and error.code == 400:
            code = json.load(error).get('error')
            if refreshing:
                if code in ('invalid_grant','interaction_required','consent_required','login_required'):
                    raise SignInRequired('Microsoft wymaga ponownego logowania. Pobierz nowy kod.') from None
                raise LaunchError('Microsoft nie odnowił sesji. Spróbuj ponownie później.') from None
            if code in ('authorization_pending','slow_down'):
                return {'error':code}
            raise LaunchError('Kod wygasł lub logowanie zostało odrzucone. Pobierz nowy kod.') from None
        if url == MC+'minecraft/profile' and error.code == 404:
            raise LaunchError('Na tym koncie nie znaleziono profilu Minecraft Java.') from None
        if url == MC+'authentication/login_with_xbox' and error.code == 403:
            raise LaunchError('Minecraft odrzucił aplikację (403). Sprawdź dostęp do Java Edition lub użyj własnego zatwierdzonego ID.') from None
        if url == OAUTH+'devicecode' and error.code in (400,401,403):
            raise LaunchError('Microsoft odrzucił aplikację. Sprawdź jej ID i ustawienia logowania kodem.') from None
        raise LaunchError(f'Błąd logowania w {req.host} (HTTP {error.code}).') from None
    except OSError:
        raise LaunchError(f'Brak połączenia z {req.host}. Sprawdź internet i spróbuj ponownie.') from None


def login(client, emit, remember=True):
    client = application_id(client or PUBLIC_CLIENT)
    scope = 'XboxLive.signin offline_access' if remember else 'XboxLive.signin'
    device = request(OAUTH+'devicecode', {'client_id':client,'scope':scope}, form=True)
    code = device['user_code']
    if not re.fullmatch('[a-zA-Z0-9-]{4,24}',code):
        raise LaunchError('Microsoft zwrócił nieprawidłowy kod.')
    interval = max(2, int(device.get('interval',5)))
    uri = device.get('verification_uri', VERIFY_DEFAULT).rstrip('/')
    if uri not in VERIFY_PAGES:
        raise LaunchError('Nie rozpoznano adresu logowania Microsoft. Spróbuj ponownie.')
    ttl = min(1200,int(device['expires_in']))
    end = now()+ttl
    if ttl <= interval:
        raise LaunchError('Kod wygasł. Pobierz nowy kod.')
    emit(dict(code=code, verificationUri=uri, expiresIn=ttl,
              progress='Wpisz kod tylko na stronie Microsoft. Nie udostępniaj go innym.'))
    while now()+interval < end:
        time.sleep(interval)
        if now() >= end:
            raise LaunchError('Kod wygasł. Pobierz nowy kod.')
        token = request(OAUTH+'token',dict(client_id=client, device_code=device['device_code'],
                        grant_type='urn:ietf:params:oauth:grant-type:device_code'),form=True)
        if 'access_token' in token:
            break
        if token.get('error') == 'slow_down':
            interval += 5
        elif token.get('error') != 'authorization_pending':
            raise LaunchError('Logowanie Microsoft nie powiodło się.')
    else:
        raise LaunchError('Kod wygasł. Pobierz nowy kod.')
    emit(dict(progress='Sprawdzam konto Xbox i dostęp do Minecraft Java…', code=''))
    identity, expires = minecraft(client, token['access_token'])
    return identity, expires, token.get('refresh_token') if remember else None


def renew(client, refresh):
    token = request(OAUTH+'token',dict(client_id=client,grant_type='refresh_token',
                                       refresh_token=refresh),form=True)
    if not token.get('access_token'):
        raise LaunchError('Nie udało się odnowić sesji Microsoft. Spróbuj ponownie.')
    return token


def appearance(profile):
    """Expose only public Minecraft textures to the account preview."""
    def textures(key):
        entries=profile.get(key)
        for entry in entries if isinstance(entries,list) else ():
            if not isinstance(entry,dict):
                continue
            url=entry.get('url')
            if isinstance(url,str) and re.fullmatch(r'https?://textures\.minecraft\.net/texture/[a-fA-F0-9]{32,64}',url):
                yield entry,url.replace('http:', 'https:', 1)

    capes=[]
    for entry,url in textures('capes'):
        alias=entry.get('alias')
        capes.append(dict(url=url,active=entry.get('state')=='ACTIVE',
                          name=alias.strip()[:48] if isinstance(alias,str) else ''))
    capes.sort(key=lambda item:not item['active'])
    for entry,url in textures('skins'):
        if entry.get('state')=='ACTIVE':
            return dict(skin=url,slim=entry.get('variant')=='SLIM',capes=capes)
    skin,slim=default_skin(profile['id']) if not profile.get('skins') else ('',False)
    return dict(skin=skin,slim=slim,capes=capes)


def default_skin(player_id):
    # Minecraft's DefaultPlayerSkin selects one of 18 bundled skins by UUID.hashCode().
    import base64
    import zipfile
    import engine
    names=('alex','ari','efe','kai','makena','noor','steve','sunny','zuri')
    value=uuid.UUID(player_id).int
    code=(value ^ (value>>32) ^ (value>>64) ^ (value>>96)) & 0xffffffff
    index=(code if code<2**31 else code-2**32) % (2*len(names))
    slim=index<len(names)
    model='slim' if slim else 'wide'
    texture=f'assets/minecraft/textures/entity/player/{model}/{names[index%len(names)]}.png'
    for version in engine.VERSIONS:
        try:
            with zipfile.ZipFile(engine.ROOT/'versions'/version/(version+'.jar')) as jar:
                with jar.open(texture) as source:
                    data=source.read(65537)
            if len(data)<=65536 and data.startswith(b'\x89PNG\r\n\x1a\n'):
                return 'data:image/png;base64,'+base64.b64encode(data).decode('ascii'),slim
        except (OSError,KeyError,zipfile.BadZipFile):
            continue
    return '',slim


def minecraft(client, access_token):
    xbox = request('https://user.auth.xboxlive.com/user/authenticate', {
        'Properties':{'AuthMethod':'RPS','SiteName':'user.auth.xboxlive.com',
                      'RpsTicket':'d='+access_token},
        'RelyingParty':'http://auth.xboxlive.com','TokenType':'JWT'})
    xsts = request('https://xsts.auth.xboxlive.com/xsts/authorize', {
        'Properties':{'SandboxId':'RETAIL','UserTokens':[xbox['Token']]},
        'RelyingParty':'rp://api.minecraftservices.com/','TokenType':'JWT'})
    claims = xsts['DisplayClaims']['xui'][0]
    minecraft = request(MC+'authentication/login_with_xbox',{
        'identityToken':'XBL3.0 x='+claims['uhs']+';'+xsts['Token']})
    access = minecraft['access_token']
    if not request(MC+'entitlements/mcstore',bearer=access).get('items'):
        raise LaunchError('To konto nie ma aktywnego dostępu do Minecraft Java.')
    profile = request(MC+'minecraft/profile',bearer=access)
    identity = dict(appearance=appearance(profile), auth_player_name=profile['name'], auth_uuid=uuid.UUID(profile['id']).hex,
                    auth_access_token=access, clientid=client, auth_xuid=str(claims.get('xid','')))
    lifetime = int(minecraft['expires_in'])
    if lifetime <= 60:
        raise LaunchError('Minecraft zwrócił zbyt krótki czas sesji. Spróbuj ponownie później.')
    return identity, now()+lifetime-60
