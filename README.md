# GreenGarden

Flutter-приложение ухода за растениями (T16, PAM): растения, журнал полива,
напоминания, профиль, JWT-авторизация и фотографии.

L2–L4 завершены. L5: Flutter/Riverpod/Dio + собственный Python/FastAPI backend.
Клиент: `application/application/`. Сервер: `server/`,
[запуск и контракт API](server/README.md). L6 (offline-кэш/release) ещё не выполнялся.

## Локальный запуск

Сначала запустите сервер по инструкции в `server/README.md`, затем:

```sh
cd application/application
flutter pub get
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

| Устройство | API_BASE_URL |
| --- | --- |
| macOS, iOS simulator, браузер на ноутбуке | `http://localhost:8080` |
| Android emulator | `http://10.0.2.2:8080` |
| Физический телефон | `http://<LAN-IP-ноутбука>:8080` |

URL задаётся во время сборки: после изменения `--dart-define` нужен перезапуск.
Android debug разрешает HTTP для локальной разработки; release рассчитывает на HTTPS.
Сессия хранится в `flutter_secure_storage`, пароль не сохраняется. При запуске
восстанавливается сессия; защищённые маршруты доступны после входа. 401 вызывает
одну общую попытку refresh для одновременных запросов; неуспех удаляет сессию
и возвращает на login. Если refresh-токен отсутствует, сразу выполняется logout.
Для веба secure storage требует HTTPS или localhost
([документация пакета](https://pub.dev/packages/flutter_secure_storage)).

Список растений ищет на сервере после паузы ввода 350 мс; кнопка **Load more**
загружает следующую страницу (20 растений). **Retry** повторяет запрос с тем же поиском.
Фото выбирается из галереи, загружается multipart на `/files`, затем его URL
сохраняется в растении. Настройки доступа к галерее и Keychain добавлены для iOS/macOS
([image_picker](https://pub.dev/packages/image_picker)).

## Архитектура L5

```mermaid
flowchart LR
  UI[Экраны] --> P[Riverpod providers]
  P --> I[Интерфейсы репозиториев L4]
  I --> R[Remote repositories / Dio]
  R --> API[FastAPI / SQLite / uploads]
  R --> S[Secure storage: JWT / refresh]
  R -->|401 и неуспешный refresh| A[AuthNotifier]
  A --> G[GoRouter: login]
```

Модели L4 сохранены; преобразование числовых ID API в строковые ID моделей,
пагинированного конверта и относительных URL выполняется в remote-слое.
Источник данных меняется в `repositories_provider.dart`. Изменения экранов относятся
к авторизации, загрузке фото, серверному поиску/пагинации, retry и обработке сетевых ошибок.
Mock-репозитории перенесены из production `lib/` в `test/fixtures/mocks/` для L6;
приложение всегда использует сервер и не подменяет ошибку offline-данными.
Использованы Riverpod, Dio и secure storage из принятого плана; примеры методички
на Provider/http/shared_preferences адаптированы к этой архитектуре.

## Проверки

```sh
cd application/application
flutter analyze
flutter test
```

HTTP-тест Flutter против настоящего сервера (отдельный тестовый DATA_DIR):

```sh
# терминал 1, из корня репозитория
cd server
DATA_DIR=/tmp/green-garden-l5-check PORT=18080 .venv/bin/python -m app.main

# терминал 2, из корня репозитория
cd application/application
flutter test --dart-define=LIVE_API=true \
  --dart-define=API_BASE_URL=http://127.0.0.1:18080 test/remote/live_api_test.dart
```

Без `LIVE_API=true` сетевой тест пропускается; остальные тесты работают без сервера.
Покрыты JWT/refresh и его гонки, multipart retry, ошибки HTTP/сети/формата,
remote CRUD, конверты API, навигация, вход/выход, сохранённая сессия, поиск и страницы.

Для защиты ещё нужны запуск на целевом устройстве, собственные скриншоты/отчёт и
официальный набор `conformance/`, отсутствующий в предоставленных материалах.
