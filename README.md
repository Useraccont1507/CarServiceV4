# CarService

Журнал для відстеження сервісного обслуговування автомобілів. Baseline-версія для Лабораторної роботи №1.

**Стек:** Swift 6.0, Vapor 4, Fluent ORM, PostgreSQL, JWT

---

## Опис домену

Система для власників автомобілів — цифровий облік усіх сервісних подій (заправки, ремонти, планові ТО). Кожен користувач має доступ лише до власних даних. Валідація інваріантів гарантує цілісність журналу.

---

## Швидкий старт

### Вимоги

- [Docker](https://www.docker.com/get-started) та Docker Compose

### Запуск

```bash
# 1. Клонувати репозиторій
git clone <repo-url>
cd CarService

# 2. Зібрати образ і запустити (перший раз — займає кілька хвилин)
docker-compose up --build

# Або у фоновому режимі:
docker-compose up --build -d
```

Сервер доступний на `http://localhost:8080`.

### Зупинка

```bash
# Зупинити контейнери (дані збережено)
docker-compose down

# Зупинити і повністю очистити базу даних
docker-compose down -v
```

### Перезапуск після змін у коді

```bash
docker-compose down -v && docker-compose up --build
```

### Змінні середовища (опційно)

| Змінна | За замовчуванням | Опис |
|--------|-----------------|------|
| `JWT_SECRET` | `default-secret-change-in-production` | Секрет для підпису JWT |
| `DATABASE_HOST` | `db` | Хост PostgreSQL |
| `DATABASE_NAME` | `vapor_database` | Назва бази даних |
| `DATABASE_USERNAME` | `vapor_username` | Користувач БД |
| `DATABASE_PASSWORD` | `vapor_password` | Пароль БД |

Задати можна через `.env` файл або прапор `-e` у Docker.

---

## Автентифікація

Реалізована через **JWT (JSON Web Token)**. Токен живе **1 годину**.

Усі запити до `/api/events/*` вимагають заголовок:

```
Authorization: Bearer <accessToken>
```

---

### POST /auth/register

Реєстрація нового користувача.

**Request**

```http
POST /auth/register
Content-Type: application/json

{
  "username": "john_doe",
  "password": "secret123"
}
```

**Responses**

| Статус | Опис |
|--------|------|
| `201 Created` | Користувача створено |
| `400 Bad Request` | `username` < 3 символів або `password` < 8 символів |
| `409 Conflict` | Користувач з таким іменем вже існує |

**Приклад 201:**
```json
{
  "id": "550e8400-e29b-41d4-a716-446655440000",
  "username": "john_doe"
}
```

---

### POST /auth/login

Вхід і отримання JWT-токена.

**Request**

```http
POST /auth/login
Content-Type: application/json

{
  "username": "john_doe",
  "password": "secret123"
}
```

**Responses**

| Статус | Опис |
|--------|------|
| `200 OK` | Повертає `accessToken` |
| `401 Unauthorized` | Невірні облікові дані |

**Приклад 200:**
```json
{
  "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
}
```

---

## API — Сервісні події

Всі ендпоінти нижче вимагають валідний JWT-токен у заголовку.

---

### GET /api/events

Отримати всі події поточного користувача.

**Request**

```http
GET /api/events
Authorization: Bearer <token>
```

**Response 200:**
```json
[
  {
    "id": "550e8400-e29b-41d4-a716-446655440001",
    "type": "service",
    "title": "Заміна мастила",
    "amount": 2500.0,
    "mileage": 125000,
    "carName": "Audi A4",
    "note": "VAG 0W-30",
    "createdAt": "2026-04-25T10:00:00Z"
  }
]
```

---

### POST /api/events

Створити нову подію.

**Request**

```http
POST /api/events
Authorization: Bearer <token>
Content-Type: application/json

{
  "type": "service",
  "title": "Заміна мастила",
  "amount": 2500.0,
  "mileage": 125000,
  "carName": "Audi A4",
  "note": "VAG 0W-30"
}
```

| Поле | Тип | Обов'язкове | Опис |
|------|-----|-------------|------|
| `type` | string (enum) | Так | `service`, `repair`, `fuel`, `other` |
| `title` | string | Так | Назва події (непорожня) |
| `amount` | number | Так | Вартість (≥ 0) |
| `mileage` | integer | Так | Пробіг в км (≥ 0) |
| `carName` | string | Так | Назва автомобіля |
| `note` | string | Ні | Додаткова нотатка |

**Responses**

| Статус | Опис |
|--------|------|
| `201 Created` | Подію створено, повертає об'єкт події |
| `400 Bad Request` | Порушено інваріанти (від'ємні значення, порожній `title`, невалідний `type`) |
| `401 Unauthorized` | Токен відсутній або невалідний |

---

### GET /api/events/:eventID

Отримати деталі конкретної події.

**Request**

```http
GET /api/events/550e8400-e29b-41d4-a716-446655440001
Authorization: Bearer <token>
```

**Responses**

| Статус | Опис |
|--------|------|
| `200 OK` | Повертає об'єкт події |
| `404 Not Found` | Подія не існує або не належить поточному користувачу |

---

### PUT /api/events/:eventID

Оновити існуючу подію. Можна передавати лише змінені поля.

**Request**

```http
PUT /api/events/550e8400-e29b-41d4-a716-446655440001
Authorization: Bearer <token>
Content-Type: application/json

{
  "amount": 2800.0,
  "note": "VAG 0W-40 (синтетика)"
}
```

**Responses**

| Статус | Опис |
|--------|------|
| `200 OK` | Повертає оновлений об'єкт події |
| `400 Bad Request` | Порушено інваріанти |
| `404 Not Found` | Подія не знайдена |

---

### DELETE /api/events/:eventID

Видалити подію.

**Request**

```http
DELETE /api/events/550e8400-e29b-41d4-a716-446655440001
Authorization: Bearer <token>
```

**Responses**

| Статус | Опис |
|--------|------|
| `204 No Content` | Успішно видалено |
| `404 Not Found` | Подія не знайдена |

---

## Коди відповідей

| Код | Значення |
|-----|----------|
| `200 OK` | Запит успішний |
| `201 Created` | Ресурс створено |
| `204 No Content` | Успішно, без тіла відповіді |
| `400 Bad Request` | Помилка валідації даних |
| `401 Unauthorized` | Токен відсутній, прострочений або невалідний |
| `404 Not Found` | Ресурс не знайдено або не належить користувачу |
| `409 Conflict` | Конфлікт (наприклад, дублікат username) |

---

## Моделі даних

### ServiceEvent

```json
{
  "id": "UUID",
  "type": "service | repair | fuel | other",
  "title": "string",
  "amount": 0.0,
  "mileage": 0,
  "carName": "string",
  "note": "string | null",
  "createdAt": "ISO 8601 timestamp"
}
```

### Типи подій (`type`)

| Значення | Опис |
|----------|------|
| `service` | Планове технічне обслуговування |
| `repair` | Ремонт |
| `fuel` | Заправка |
| `other` | Інше |

---

## Структура БД

### Таблиця `User`

| Колонка | Тип | Обмеження |
|---------|-----|-----------|
| `id` | UUID | Primary Key |
| `userName` | String | Unique, Not Null |
| `passHash` | String | Not Null (Bcrypt) |

### Таблиця `ServiceEvent`

| Колонка | Тип | Обмеження |
|---------|-----|-----------|
| `id` | UUID | Primary Key |
| `userID` | UUID | Foreign Key → User.id |
| `type` | Enum | Not Null |
| `title` | String | Not Null |
| `amount` | Double | Not Null, ≥ 0 |
| `mileage` | Int | Not Null, ≥ 0 |
| `carName` | String | Not Null |
| `note` | String | Nullable |
| `createdAt` | Timestamp | Auto |

---

## Архітектурні рішення

1. **Stateless** — сервер не зберігає сесії. Вся інформація про користувача знаходиться в JWT payload (`sub` = UUID користувача, `exp` = час закінчення дії).

2. **Password Safety** — паролі зберігаються як незворотні хеші через **Bcrypt**.

3. **Ownership Protection** — кожен `GET`, `PUT`, `DELETE` на `/api/events/:id` перевіряє, що `event.userID == currentUserID`. Чужі записи повертають `404`, а не `403`, щоб не розкривати факт існування ресурсу.

4. **Invariant Validation** — домен захищений на рівні бізнес-логіки:
   - `type` перевіряється через `Enum` (неможливо передати довільний рядок)
   - `amount` та `mileage` не можуть бути від'ємними
   - `title` не може бути порожнім

5. **Async/Await** — повністю асинхронна обробка запитів через Swift Concurrency + SwiftNIO.

---

## Самоаналіз

### 1. Де живе бізнес-логіка?

Уся бізнес-логіка зосереджена безпосередньо в контролерах — `AuthController` та `ServiceEventController`. Саме там відбувається валідація вхідних даних (перевірка довжини логіна та пароля, невід'ємності `amount` і `mileage`, непорожності `title`), перевірка власності записів і прийняття рішень про відхилення запиту. Окремого сервісного шару або об'єктів-обробників не існує. Це типовий підхід для невеликих baseline-проектів, але в разі зростання логіки він призводить до "товстих контролерів", які важко підтримувати та тестувати.

### 2. Як пов'язані моделі БД і бізнес-логіка?

ORM-моделі (`User`, `ServiceEvent`) використовуються безпосередньо як бізнес-об'єкти і водночас як DTO для HTTP-відповідей (через конформанс `Content`). Немає окремого шару доменних об'єктів чи DTO-маперів. Такий підхід зручний для старту, але жорстко прив'язує бізнес-правила до схеми бази даних — будь-яка зміна в моделі Fluent автоматично впливає на API-контракт і навпаки.

### 3. Наскільки легко було б замінити базу даних?

Перехід з PostgreSQL на MongoDB вимагав би змін у кількох місцях: `configure.swift` (заміна драйвера і конфігурації), `Package.swift` (інша залежність), усі файли міграцій (інший синтаксис схеми), а також моделі — якщо MongoDB-драйвер для Fluent має інші вимоги до property wrappers. Сама бізнес-логіка в контролерах залежить від `req.db` через протокол `Database`, тому теоретично контролери змінювати не потрібно. Загалом це 5–7 файлів, що є прийнятним для проекту такого розміру, але свідчить про відсутність повної ізоляції від інфраструктури.

### 4. Наскільки складно було тестувати?

Unit-тести бізнес-логіки в поточній архітектурі неможливо запустити без підняття бази даних і Vapor-додатку, оскільки вся логіка прив'язана до `Request` і `req.db`. Щоб перевірити, чи правильно валідується від'ємний `amount`, потрібен повноцінний HTTP-запит через тестовий сервер. Fluent надає `AsyncMigrationTestCase` і `XCTVapor` для інтеграційних тестів із реальною (тестовою) БД, але це значно повільніше за чисті unit-тести. Для покращення ситуації бізнес-логіку варто було б винести в окремі сервіси без залежності від фреймворку.

---

## Документація

- [Use Cases](docs/use-cases.md) — формалізовані сценарії використання системи
