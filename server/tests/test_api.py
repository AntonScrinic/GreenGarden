"""Contract and domain integration tests using an isolated on-disk SQLite DB."""
import hashlib
import os
import tempfile
import time
import unittest
from pathlib import Path

# Must be set before importing the application. Never use a developer's app.db.
_test_data = tempfile.TemporaryDirectory()
os.environ['DATA_DIR'] = _test_data.name
os.environ['JWT_SECRET'] = 'integration-test-secret'

import jwt
from fastapi.testclient import TestClient
from app.main import app
from app.db import conn
from app.auth import JWT_SECRET


class ApiTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.client = TestClient(app)

    def setUp(self):
        for table in ['refresh_tokens', 'watering_logs', 'reminders', 'plants', 'notes', 'files', 'users']:
            conn.execute('DELETE FROM ' + table)
        self.session = self.register('owner@test.md')
        self.headers = {'Authorization': 'Bearer ' + self.session['token']}

    def register(self, email):
        response = self.client.post('/auth/register', json={'email': email, 'name': 'Ana', 'password': 'secret123'})
        self.assertEqual(response.status_code, 201)
        return response.json()

    def create_plant(self, **changes):
        body = {'name': 'Monstera', 'species': 'Deliciosa', 'wateringIntervalDays': 7, **changes}
        response = self.client.post('/plants', headers=self.headers, json=body)
        self.assertEqual(response.status_code, 201, response.text)
        return response.json()

    def test_auth_template_contract(self):
        self.assertEqual(self.client.get('/health').json(), {'status': 'ok'})
        self.assertEqual(self.client.get('/notes').status_code, 401)
        self.assertEqual(self.client.get('/me', headers=self.headers).json()['email'], 'owner@test.md')
        duplicate = self.client.post('/auth/register', json={'email': 'owner@test.md', 'name': 'Ana', 'password': 'secret123'})
        self.assertEqual(duplicate.status_code, 409)
        self.assertEqual(duplicate.json()['error']['code'], 'EMAIL_TAKEN')
        wrong = self.client.post('/auth/login', json={'email': 'owner@test.md', 'password': 'wrong'})
        self.assertEqual(wrong.status_code, 401)
        good = self.client.post('/auth/login', json={'email': 'owner@test.md', 'password': 'secret123'})
        self.assertEqual(good.status_code, 200)
        claims = jwt.decode(good.json()['token'], JWT_SECRET, algorithms=['HS256'])
        self.assertEqual(claims['sub'], str(self.session['user']['id']))
        self.assertEqual(claims['exp'] - claims['iat'], 7 * 86400)
        password_hash = conn.execute('SELECT password_hash FROM users').fetchone()[0]
        self.assertNotEqual(password_hash, 'secret123')

    def test_refresh_rotation_revocation_expiry(self):
        old = self.session['refreshToken']
        fresh = self.client.post('/auth/refresh', json={'refreshToken': old})
        self.assertEqual(fresh.status_code, 200)
        self.assertNotEqual(fresh.json()['refreshToken'], old)
        self.assertEqual(self.client.post('/auth/refresh', json={'refreshToken': old}).status_code, 401)
        self.assertEqual(self.client.post('/auth/logout', json={'refreshToken': fresh.json()['refreshToken']}).status_code, 204)
        self.assertEqual(self.client.post('/auth/refresh', json={'refreshToken': fresh.json()['refreshToken']}).status_code, 401)
        token = self.client.post('/auth/login', json={'email': 'owner@test.md', 'password': 'secret123'}).json()['refreshToken']
        conn.execute('UPDATE refresh_tokens SET expires_at = 0 WHERE token_hash = ?', (hashlib.sha256(token.encode()).hexdigest(),))
        self.assertEqual(self.client.post('/auth/refresh', json={'refreshToken': token}).status_code, 401)

    def test_invalid_expired_and_changed_secret_jwt(self):
        for token in ['garbage', jwt.encode({'sub': '1', 'exp': 0}, JWT_SECRET, algorithm='HS256'),
                      jwt.encode({'sub': '1', 'exp': int(time.time())+1000}, 'other-secret', algorithm='HS256')]:
            response = self.client.get('/plants', headers={'Authorization': 'Bearer '+token})
            self.assertEqual(response.status_code, 401)

    def test_notes_base_crud_search_pagination(self):
        created = self.client.post('/notes', headers=self.headers, json={'title': 'Покупки', 'content': 'Milk'})
        self.assertEqual(created.status_code, 201)
        item_id = created.json()['id']
        listing = self.client.get('/notes', headers=self.headers, params={'search': 'Покуп', 'page': 1, 'limit': 1}).json()
        self.assertEqual(listing['total'], 1)
        self.assertEqual(listing['items'][0]['id'], item_id)
        self.assertEqual(self.client.get(f'/notes/{item_id}', headers=self.headers).status_code, 200)
        self.assertEqual(self.client.put(f'/notes/{item_id}', headers=self.headers, json={'title': 'Changed'}).status_code, 200)
        self.assertEqual(self.client.delete(f'/notes/{item_id}', headers=self.headers).status_code, 204)
        self.assertEqual(self.client.get(f'/notes/{item_id}', headers=self.headers).status_code, 404)

    def test_plants_crud_server_ids_and_persistence(self):
        plant = self.create_plant(id='client-id', userId='someone-else')
        self.assertIsInstance(plant['id'], int)
        self.assertEqual(plant['userId'], self.session['user']['id'])
        item_id = plant['id']
        self.assertEqual(self.client.get(f'/plants/{item_id}', headers=self.headers).json(), plant)
        updated = self.client.put(f'/plants/{item_id}', headers=self.headers, json={**plant, 'name': 'Fern', 'wateringIntervalDays': 2})
        self.assertEqual(updated.json()['name'], 'Fern')
        import sqlite3
        with sqlite3.connect(Path(_test_data.name)/'app.db') as independent:
            self.assertEqual(independent.execute('SELECT name FROM plants WHERE id=?', (item_id,)).fetchone()[0], 'Fern')
        self.assertEqual(self.client.delete(f'/plants/{item_id}', headers=self.headers).status_code, 204)
        self.assertEqual(self.client.get(f'/plants/{item_id}', headers=self.headers).status_code, 404)

    def test_plants_pagination_search_and_validation(self):
        for index in range(23):
            self.create_plant(name=f'Plant {index}')
        first = self.client.get('/plants', headers=self.headers).json()
        second = self.client.get('/plants?page=2', headers=self.headers).json()
        self.assertEqual((len(first['items']), len(second['items']), first['total']), (20, 3, 23))
        self.assertFalse(set(p['id'] for p in first['items']) & set(p['id'] for p in second['items']))
        self.assertEqual(self.client.get('/plants?search=Plant%2022', headers=self.headers).json()['total'], 1)
        for body in [{}, {'name': ' ', 'wateringIntervalDays': 1}, {'name': 'X', 'wateringIntervalDays': 0},
                     {'name': 'X', 'wateringIntervalDays': True}, {'name': 'X', 'wateringIntervalDays': '7'}]:
            self.assertEqual(self.client.post('/plants', headers=self.headers, json=body).status_code, 400)

    def test_logs_reminders_filters_toggle_cascade(self):
        first, second = self.create_plant(), self.create_plant(name='Aloe')
        log = self.client.post('/watering-logs', headers=self.headers, json={'plantId': first['id'], 'date': '2026-11-29T12:00:00Z', 'note': 'Watered'})
        self.assertEqual(log.status_code, 201)
        reminder = self.client.post('/reminders', headers=self.headers, json={'plantId': first['id'], 'type': 'watering', 'dueDate': '2026-12-01T12:00:00Z', 'isDone': False})
        self.assertEqual(reminder.status_code, 201)
        value = reminder.json()
        toggled = self.client.put(f"/reminders/{value['id']}", headers=self.headers, json={**value, 'isDone': True})
        self.assertIs(toggled.json()['isDone'], True)
        self.assertEqual(self.client.get(f"/reminders/{value['id']}", headers=self.headers).status_code, 200)
        for route in ['/watering-logs', '/reminders']:
            self.assertEqual(self.client.get(route, headers=self.headers, params={'plantId': first['id']}).json()['total'], 1)
            self.assertEqual(self.client.get(route, headers=self.headers, params={'plantId': second['id']}).json()['total'], 0)
        self.client.delete(f"/plants/{first['id']}", headers=self.headers)
        self.assertEqual(self.client.get('/watering-logs', headers=self.headers).json()['total'], 0)
        self.assertEqual(self.client.get('/reminders', headers=self.headers).json()['total'], 0)

    def test_user_isolation_for_every_domain_route(self):
        plant = self.create_plant()
        log = self.client.post('/watering-logs', headers=self.headers, json={'plantId': plant['id'], 'date': '2026-11-29T12:00:00Z'}).json()
        reminder = self.client.post('/reminders', headers=self.headers, json={'plantId': plant['id'], 'type': 'watering', 'dueDate': '2026-12-01T12:00:00Z'}).json()
        other = {'Authorization': 'Bearer '+self.register('other@test.md')['token']}
        for route in ['/plants', '/watering-logs', '/reminders']:
            self.assertEqual(self.client.get(route, headers=other).json()['total'], 0)
        for route in [f"/plants/{plant['id']}", f"/reminders/{reminder['id']}"]:
            self.assertEqual(self.client.get(route, headers=other).status_code, 404)
            self.assertEqual(self.client.put(route, headers=other, json={}).status_code, 404)
            self.assertEqual(self.client.delete(route, headers=other).status_code, 404)
        self.assertEqual(self.client.delete(f"/watering-logs/{log['id']}", headers=other).status_code, 404)
        for route, body in [('/watering-logs', {'plantId': plant['id'], 'date': '2026-11-29'}),
                            ('/reminders', {'plantId': plant['id'], 'type': 'watering', 'dueDate': '2026-11-29'})]:
            self.assertEqual(self.client.post(route, headers=other, json=body).status_code, 404)
        self.assertEqual(self.client.get('/watering-logs', headers=other, params={'plantId': plant['id']}).status_code, 404)

    def test_files_binary_roundtrip_malformed_size_limit(self):
        content = b'\x89PNG\r\n\x1a\nplant-photo'
        uploaded = self.client.post('/files', headers=self.headers, files={'file': ('plant.png', content, 'image/png')})
        self.assertEqual(uploaded.status_code, 201)
        meta = uploaded.json()
        downloaded = self.client.get(meta['url'])
        self.assertEqual(downloaded.content, content)
        self.assertEqual(downloaded.headers['content-type'], 'image/png')
        self.assertEqual(downloaded.headers['x-content-type-options'], 'nosniff')
        self.assertIn('sandbox', downloaded.headers['content-security-policy'])
        self.assertEqual(self.client.post('/files', headers={**self.headers, 'Content-Type': 'multipart/form-data; boundary=X'}, content=b'broken').status_code, 400)
        self.assertEqual(self.client.post('/files', headers=self.headers, files={'file': ('big.png', b'x'*(5*1024*1024+1), 'image/png')}).status_code, 400)

    def test_validation_standard_error_and_deletions(self):
        self.assertEqual(self.client.post('/plants', headers=self.headers, content='not json').status_code, 400)
        plant = self.create_plant()
        for route, body in [('/watering-logs', {'plantId': plant['id'], 'date': 'bad'}),
                            ('/reminders', {'plantId': plant['id'], 'type': 'bad', 'dueDate': '2026-12-01'})]:
            response = self.client.post(route, headers=self.headers, json=body)
            self.assertEqual(response.status_code, 400)
            self.assertEqual(response.json()['error']['code'], 'VALIDATION_ERROR')
        log = self.client.post('/watering-logs', headers=self.headers, json={'plantId': plant['id'], 'date': '2026-11-29'}).json()
        reminder = self.client.post('/reminders', headers=self.headers, json={'plantId': plant['id'], 'type': 'other', 'dueDate': '2026-12-01'}).json()
        for route in [f"/watering-logs/{log['id']}", f"/reminders/{reminder['id']}"]:
            self.assertEqual(self.client.delete(route, headers=self.headers).status_code, 204)
            self.assertEqual(self.client.delete(route, headers=self.headers).status_code, 404)
        self.assertEqual(self.client.get('/missing').json()['error']['code'], 'NOT_FOUND')


if __name__ == '__main__':
    unittest.main()
