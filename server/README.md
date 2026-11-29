# GreenGarden backend — L5

Python/FastAPI, SQLite. Основа — предоставленный шаблон `Indrumarii/python`.
Базовые `/health`, `/auth/register`, `/auth/login`, `/me`, CRUD `/notes` и `/files`
сохранены. Данные, загруженные файлы и refresh-токены переживают перезапуск.

## Запуск

Из корня репозитория:

```sh
python3 -m venv server/.venv
server/.venv/bin/pip install -r server/requirements.txt
cd server
.venv/bin/python -m app.main
```

API: `http://localhost:8080`, интерактивная документация: `/docs`, OpenAPI: `/openapi.json`.
Настройки: `PORT` (8080), `JWT_SECRET` (`dev-secret-change-me`),
`DATA_DIR` (по умолчанию папка `server/`). SQLite `app.db` и `uploads/` создаются
автоматически и исключены из Git. Это локальная конфигурация для лабораторной,
с открытым CORS, как в шаблоне. Отдельный серверный SQLite не является offline-кэшем Flutter из L6.

## Контракт

Авторизация: `Authorization: Bearer <token>`. Пароли хешируются bcrypt;
JWT HS256 содержит `sub`, `iat`, `exp` (7 дней, как в шаблоне).

| Метод | Маршрут | Назначение |
| --- | --- | --- |
| POST | `/auth/register` | `{name,email,password}` → 201 `{token,user,refreshToken}` |
| POST | `/auth/login` | `{email,password}` → `{token,user,refreshToken}` |
| GET | `/me` | Текущий пользователь |
| POST | `/auth/refresh` | `{refreshToken}` → `{token,refreshToken}`; ротация |
| POST | `/auth/logout` | `{refreshToken}` → 204; отзыв refresh-токена |
| GET/POST | `/plants` | Список / создание растения |
| GET/PUT/DELETE | `/plants/{id}` | Чтение / изменение / удаление |
| GET/POST | `/watering-logs` | Список / запись полива |
| DELETE | `/watering-logs/{id}` | Удаление записи |
| GET/POST | `/reminders` | Список / создание напоминания |
| GET/PUT/DELETE | `/reminders/{id}` | Чтение / изменение / удаление |
| POST | `/files` | multipart, поле `file`, лимит тела запроса 5 МБ |
| GET | `/files/{id}` | Публичное получение байтов для `Image.network` |

Refresh/logout — расширения базового шаблона из краткого плана L5.
Refresh-токены случайные, хранятся в SQLite как SHA-256, живут 30 дней и
заменяются при каждом использовании. Старый refresh повторно не принимается.
Logout отзывает refresh, уже выданный access JWT живёт до `exp`.

У списков `page=1`, `limit=20` (максимум 100), `search=`. Ответ:

```json
{"items": [], "page": 1, "limit": 20, "total": 0}
```

`/plants` ищет по имени/виду, `/watering-logs` — по заметке,
`/reminders` — по типу. Последние два поддерживают `plantId`.
ID числовые, назначаются сервером; `userId` берётся из JWT, присланные клиентом
`id`/`userId` не определяют владельца. Доступ к чужому объекту и ссылка на чужое
растение отвечают 404. Удаление растения удаляет связанные поливы и напоминания.
Даты принимаются в ISO-8601, сохраняются в UTC; дата без часового пояса трактуется как UTC.

Ошибка: `{"error":{"code":"VALIDATION_ERROR","message":"..."}}`;
коды 400/401/404/409 соответствуют шаблону. Удаление возвращает 204 без JSON.
Фото: 201 `{id,url,name,size,mimeType}`, `url` относительный (`/files/7`).
Скачивание сохраняет защитные заголовки исходного шаблона.

## Проверка

```sh
server/.venv/bin/pip install -r server/requirements-dev.txt
cd server
.venv/bin/python -m unittest discover -s tests -v
```

Тесты используют отдельную временную SQLite, не изменяя `server/app.db`.
Проверяются базовый auth/notes/files, JWT, ротация и отзыв refresh, CRUD темы,
пагинация и поиск, изоляция пользователей, внешние ключи и сохранение на диск.
Это собственные интеграционные тесты. Официальные `conformance/` и `openapi.yaml`
из комплекта курса не были предоставлены; их 37 проверок не запускались.

Минимальная сессия curl (после регистрации подставить token):

```sh
curl -i http://localhost:8080/health
curl -i http://localhost:8080/plants
curl -i -X POST http://localhost:8080/auth/register \
  -H 'Content-Type: application/json' \
  -d '{"email":"ana@test.md","password":"secret123","name":"Ana"}'
curl -i -X POST http://localhost:8080/plants \
  -H 'Authorization: Bearer TOKEN' -H 'Content-Type: application/json' \
  -d '{"name":"Monstera","species":"Deliciosa","wateringIntervalDays":7}'
curl -G http://localhost:8080/plants \
  -H 'Authorization: Bearer TOKEN' --data-urlencode 'search=Monstera'
```
