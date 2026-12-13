"""Run with firebase emulators:exec --project demo-smartswine --only firestore,storage."""
import base64
import json
import time
import urllib.error
import urllib.parse
import urllib.request

PROJECT = 'demo-smartswine'
DB = f'http://127.0.0.1:18780/v1/projects/{PROJECT}/databases/(default)/documents'
STORAGE = 'http://127.0.0.1:18799/v0/b/demo-smartswine.appspot.com/o'


def token(uid):
    def encode(data):
        return base64.urlsafe_b64encode(json.dumps(data).encode()).decode().rstrip('=')
    now = int(time.time())
    return (encode({'alg': 'none', 'typ': 'JWT'}) + '.' + encode({
        'iss': f'https://securetoken.google.com/{PROJECT}', 'aud': PROJECT,
        'sub': uid, 'user_id': uid, 'iat': now, 'exp': now + 3600,
        'firebase': {'sign_in_provider': 'password'},
    }) + '.')


def call(method, url, uid=None, data=None, content_type='application/json', storage=False, extra_headers=None):
    headers = {'Content-Type': content_type}
    if extra_headers:
        headers.update(extra_headers)
    if uid:
        headers['Authorization'] = ('Firebase ' if storage else 'Bearer ') + token(uid)
    request = urllib.request.Request(url, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(request, timeout=15) as response:
            return response.status
    except urllib.error.HTTPError as exc:
        return exc.code


def expect(label, status, allowed):
    assert status in allowed, f'{label}: HTTP {status}, esperado {allowed}'
    print(f'OK: {label}')


record = DB + '/prediction_logs/test-id'
path = 'prediction_images/alice/test-id'
obj = STORAGE + '/' + urllib.parse.quote(path, safe='')
fields = {'fields': {'user_id': {'stringValue': 'alice'}, 'stage_predicted': {'stringValue': 'destete'},
                     'image_path': {'stringValue': path}, 'shared': {'booleanValue': False}}}
expect('crear registro propio', call('PATCH', record, 'alice', json.dumps(fields).encode()), [200])
expect('leer registro privado propio', call('GET', record, 'alice'), [200])
expect('otro usuario no lee registro privado', call('GET', record, 'bob'), [403])
expect('otro usuario no modifica registro', call('PATCH', record + '?updateMask.fieldPaths=shared', 'bob', json.dumps({'fields': {'shared': {'booleanValue': True}}}).encode()), [403])
def upload_image(object_path):
    boundary = 'test-boundary'
    body = (b'--test-boundary\r\nContent-Type: application/json; charset=utf-8\r\n\r\n'
            b'{"contentType":"image/jpeg"}\r\n--test-boundary\r\n'
            b'Content-Type: image/jpeg\r\n\r\nfake-image-bytes\r\n--test-boundary--\r\n')
    url = STORAGE + '?name=' + urllib.parse.quote(object_path, safe='')
    return call('POST', url, 'alice', body, 'multipart/related; boundary=' + boundary,
                True, {'X-Goog-Upload-Protocol': 'multipart'})

public_path = 'shared_prediction_images/alice/test-id'
public_obj = STORAGE + '/' + urllib.parse.quote(public_path, safe='')
expect('subir foto privada propia', upload_image(path), [200])
expect('otro usuario no lee foto privada', call('GET', obj + '?alt=media', 'bob', storage=True), [403])
expect('subir copia para compartir', upload_image(public_path), [200])
expect('copia no accesible antes de compartir', call('GET', public_obj + '?alt=media', 'bob', storage=True), [403])
share = json.dumps({'fields': {'shared': {'booleanValue': True}}}).encode()
expect('compartir foto propia', call('PATCH', record + '?updateMask.fieldPaths=shared', 'alice', share), [200])
expect('otro usuario lee registro compartido', call('GET', record, 'bob'), [200])
expect('otro usuario lee copia compartida', call('GET', public_obj + '?alt=media', 'bob', storage=True), [200])
metadata_request = urllib.request.Request(public_obj, headers={'Authorization': 'Firebase ' + token('bob')})
with urllib.request.urlopen(metadata_request, timeout=15) as response:
    download_token = json.load(response)['downloadTokens'].split(',')[0]
public_url = public_obj + '?alt=media&token=' + urllib.parse.quote(download_token)
expect('enlace de copia compartida funciona mientras existe', call('GET', public_url, storage=True), [200])
expect('foto original sigue privada', call('GET', obj + '?alt=media', 'bob', storage=True), [403])
expect('otro usuario no borra copia', call('DELETE', public_obj, 'bob', storage=True), [403])
expect('propietario elimina copia compartida', call('DELETE', public_obj, 'alice', storage=True), [200, 204])
expect('eliminar copia invalida su enlace', call('GET', public_url, storage=True), [403, 404])
unshare = json.dumps({'fields': {'shared': {'booleanValue': False}}}).encode()
expect('dejar de compartir', call('PATCH', record + '?updateMask.fieldPaths=shared', 'alice', unshare), [200])
expect('otro usuario pierde acceso a la copia', call('GET', public_obj + '?alt=media', 'bob', storage=True), [403, 404])
expect('propietario borra foto privada', call('DELETE', obj, 'alice', storage=True), [200, 204])
expect('propietario borra registro', call('DELETE', record, 'alice'), [200, 204])
