# GreenGarden API

Основа — Python/FastAPI-шаблон курса из `Indrumarii/python`.
Сохранены auth, `/me`, `/notes`, `/files`, конверт ошибок и пагинация.
Добавлены только сущности T16. JWT — HS256, 7 дней; пароли — bcrypt.
Refresh отсутствует: истёкший или неподписанный текущим секретом JWT отвечает 401.

## Запуск

```sh
python3 -m venv server/.venv
server/.venv/bin/pip install -r server/requirements.txt
cd server
.venv/bin/python -m app.main
```

Настройки: `PORT=8080`, `JWT_SECRET=dev-secret-change-me`, `DATA_DIR=server/`
(по умолчанию относительно расположения модуля). `app.db` и `uploads/` создаются
автоматически, не коммитятся. `/health` проверяет доступность, `/docs` открывает Swagger,
`/openapi.json` содержит генерируемое описание API. Это локальный учебный сервер с CORS
из шаблона. Серверный SQLite не является offline-кэшем клиента из L6.

| Метод | Маршрут | Тело / ответ |
| --- | --- | --- |
| POST | `/auth/register` | `{name,email,password}` → 201 `{token,user}` |
| POST | `/auth/login` | `{email,password}` → `{token,user}` |
| GET | `/me` | `{id,name,email}` |
| GET/POST | `/plants` | Список / создание |
| GET/PUT/DELETE | `/plants/{id}` | Получение / изменение / удаление |
| GET/POST | `/watering-logs` | Список / создание |
| DELETE | `/watering-logs/{id}` | Удаление |
| GET/POST | `/reminders` | Список / создание |
| GET/PUT/DELETE | `/reminders/{id}` | Получение / изменение / удаление |
| POST | `/files` | multipart, поле `file`, тело до 5 МБ |
| GET | `/files/{id}` | Байты с исходным MIME, публично для Image.network |

Защищённые маршруты требуют `Authorization: Bearer TOKEN`. ID числовые и назначаются
сервером. Владелец растения берётся из JWT, а не из присланного `userId`.
Чужой объект отвечает 404. Удаление растения каскадно удаляет поливы и напоминания.

Списки: `?page=1&limit=20&search=`. Максимум limit — 100.
Ответ: `{"items":[],"page":1,"limit":20,"total":0}`.
Для поливов и напоминаний есть `plantId`. Поиск растений — по имени/виду,
поливов — по заметке, напоминаний — по типу.

Поля растения: `name`, `species`, `photoUrl`, `wateringIntervalDays` (целое ≥ 1).
Полив: `plantId`, `date` (ISO-8601), необязательный `note`.
Напоминание: `plantId`, `type` (watering/fertilizing/repotting/other), `dueDate`, `isDone`.
Даты сохраняются в UTC; дата без часового пояса трактуется как UTC.
Загрузка возвращает 201 `{id,url,name,size,mimeType}`, url относительный (`/files/7`).
Удаление: 204 без тела. Ошибки: `{"error":{"code":"...","message":"..."}}`,
коды VALIDATION_ERROR, UNAUTHORIZED, NOT_FOUND, EMAIL_TAKEN.

## Проверка

```sh
server/.venv/bin/pip install -r server/requirements-dev.txt
cd server
.venv/bin/python -m unittest discover -s tests -v
```

Это собственные тесты на отдельной временной SQLite. Официальный conformance-набор
не предоставлен и не подменяется ими. Старые refresh-токены от предыдущей реализации
не используются; существующие растения и аккаунты в SQLite сохраняются.

```sh
curl -i http://localhost:8080/health
curl -i http://localhost:8080/plants
curl -i -X POST http://localhost:8080/auth/register \
  -H 'Content-Type: application/json' \
  -d '{"email":"anna@test.md","password":"garden123","name":"Anna"}'
# Подставить полученный token:
curl -i -X POST http://localhost:8080/plants \
  -H 'Authorization: Bearer TOKEN' -H 'Content-Type: application/json' \
  -d '{"name":"Monstera","species":"Deliciosa","wateringIntervalDays":7}'
curl -G http://localhost:8080/plants \
  -H 'Authorization: Bearer TOKEN' --data-urlencode 'search=Monstera'
```

Для демонстрации 401 перезапустите сервер с другим `JWT_SECRET`, сохранив DATA_DIR.
При следующем запросе клиент удалит старый JWT и покажет вход. Для ошибки сети
остановите сервер, нажмите «Обновить», затем запустите сервер и нажмите «Повторить».
