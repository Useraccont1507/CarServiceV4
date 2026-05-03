# Аналіз архітектурних змін — Лабораторна робота 3

## 1. Що змінилося порівняно з лабораторною 2

### Проблема лаб. 2 — UseCases без розрізнення читання і запису

В лаб. 2 Application шар містив use cases, які однаково обробляли і команди, і запити:

```
AuthController → RegisterUserUseCase  → UserFactory → PUserRepository → UserRepository
AuthController → LoginUseCase         → PUserRepository → UserRepository

ServiceEventController → GetEventsUseCase     → PServiceRepository → ServiceRepository → ServiceEvent → DTO
ServiceEventController → GetEventByIDUseCase  → PServiceRepository → ServiceRepository → ServiceEvent → DTO
ServiceEventController → CreateEventUseCase   → ServiceFactory → PServiceRepository → ServiceRepository
ServiceEventController → UpdateEventUseCase   → PServiceRepository → ServiceRepository
ServiceEventController → DeleteEventUseCase   → PServiceRepository → ServiceRepository
```

Операції читання (`GetEventsUseCase`, `GetEventByIDUseCase`) зверталися до `PServiceRepository`, отримували `ServiceEvent` (доменну модель), і потім mapper конвертував її у `ServiceEventResponseDTO`. Домен брав участь у читанні даних, хоча в цьому не було потреби.

### Після (лаб. 3) — CQS

Application шар розділено на дві незалежні гілки:

```
[ЗАПИС]
Controller → Command → CommandHandler → Domain → PServiceRepository → ServiceRepository → DB

[ЧИТАННЯ]
Controller → Query → QueryHandler → PServiceEventReadRepository → ServiceEventReadRepository → DB
                                                                  ↓ (напряму, без доменної моделі)
                                                            ServiceEventReadModel
```

| Аспект | Лаб. 2 | Лаб. 3 |
|---|---|---|
| Application шар | `UseCases/` (7 файлів) | `Commands/` + `Queries/` |
| Читання | `UseCase → ServiceEvent → Mapper → DTO` | `QueryHandler → ServiceEventReadModel` |
| Запис | `UseCase → Factory → Repository` | `CommandHandler → Factory → Repository` |
| Повернення з запису | `ServiceEvent` (домен) | `UUID` або нічого |
| Read repository | відсутній | `PServiceEventReadRepository` в Application шарі |
| Доменна модель при GET | так (ServiceEvent) | ні (напряму з entity) |

---

## 2. Що таке CQS

CQS (Command-Query Separation) — ідея проста: одна операція або щось робить зі станом, або повертає дані, але не і те й інше одночасно.

**Command** — пише, змінює, не повертає бізнес-дані. В моєму коді команди повертають або нічого, або UUID створеного запису. Приклади: `RegisterUserCommand`, `CreateServiceEventCommand`, `DeleteServiceEventCommand`.

**Query** — читає, нічого не змінює, повертає read model. Приклади: `GetAllEventsQuery`, `GetEventByIDQuery`.

Головна перевага — передбачуваність. Якщо бачиш QueryHandler — можна бути певним що він нічого не запише в базу. З use cases лаб. 2 такої гарантії не було, треба було читати код щоб зрозуміти що відбувається.

---

## 3. Read Model — навіщо окрема структура

В лаб. 2 щоб повернути список подій GET-запитом, код проходив такий шлях:

```
ServiceEventEntity → ServiceMapper → ServiceEvent → ServiceEventResponseDTO
```

Тобто для звичайного читання створювався `ServiceEvent` з `Money`, `Mileage`, `EventType` — доменні типи, які потрібні коли ми перевіряємо інваріанти при записі. Для GET вони просто зайві.

В лаб. 3 є окрема структура `ServiceEventReadModel` де всі поля — прості типи:

```swift
struct ServiceEventReadModel: Equatable {
    let id: UUID
    let userID: UUID
    let type: String   // одразу String, не EventType
    let title: String
    let amount: Double // не Money
    let mileage: Int   // не Mileage
    let createdAt: Date
    let carName: String
    let note: String?
}
```

І `ServiceEventReadRepository` маппить entity напряму в неї без проміжного домену:

```swift
private func toReadModel(_ entity: ServiceEventEntity) -> ServiceEventReadModel {
    ServiceEventReadModel(
        id: entity.id ?? UUID(),
        userID: entity.$user.id,
        type: entity.type.rawValue,
        ...
    )
}
```

Якщо захочу додати поле тільки для відображення — змінюю лише read model і репозиторій, домен не чіпаю. Якщо додам новий інваріант до `Money` — read model про це нічого не знає і не ламається.

---

## 4. Порівняння потоку даних: CREATE та GET

### CREATE (Command сторона)

```
POST /api/events
  ↓
ServiceEventController.create()
  ↓ CreateServiceEventCommand(userID, type: "service", title, amount, mileage, ...)
CreateServiceEventCommandHandler.execute()
  ↓ guard EventType(rawValue: command.type) — валідація типу
ServiceFactory.createServiceEvent()
  ↓ Money(amount:), Mileage(mileage:) — валідація інваріантів
PServiceRepository.save()
  ↓
ServiceRepository (Fluent) → DB
  ↓ returns UUID
Controller → GetEventByIDQuery → ReadRepository → 201 Created + body
```

### GET (Query сторона)

```
GET /api/events
  ↓
ServiceEventController.index()
  ↓ GetAllEventsQuery(userID:)
GetAllEventsQueryHandler.handle()
  ↓
PServiceEventReadRepository.findAll(forUserID:)
  ↓
ServiceEventReadRepository (Fluent) → DB
  ↓ ServiceEventEntity → ServiceEventReadModel (без доменної моделі)
[ServiceEventReadModel] → [ServiceEventResponseDTO] → 200 OK
```

**Ключова різниця**: GET взагалі не торкається `ServiceEvent`, `Money`, `Mileage`, `ServiceFactory`. Коротший шлях, менше об'єктів у пам'яті, легше кешувати.

---

## 5. Окремий Read Repository — для чого

В лаб. 2 був один `PServiceRepository` з методами і читання, і запису:

```swift
protocol PServiceRepository {
    func findAll(forUserID userID: UUID) async throws -> [ServiceEvent]
    func findByID(_ id: UUID, userID: UUID) async throws -> ServiceEvent?
    func save(_ event: ServiceEvent) async throws
    func update(_ event: ServiceEvent) async throws
    func delete(id: UUID, userID: UUID) async throws
}
```

В лаб. 3 протоколи розділено:

```swift
// Domain — write side
protocol PServiceRepository {
    func findByID(_ id: UUID, userID: UUID) async throws -> ServiceEvent?
    func save(_ event: ServiceEvent) async throws
    func update(_ event: ServiceEvent) async throws
    func delete(id: UUID, userID: UUID) async throws
}

// Application/Queries — read side
protocol PServiceEventReadRepository {
    func findAll(forUserID userID: UUID) async throws -> [ServiceEventReadModel]
    func findByID(_ id: UUID, userID: UUID) async throws -> ServiceEventReadModel?
}
```

**Де живуть протоколи**: `PServiceRepository` — у `Domain/` (бо команди проходять через домен і залежать від нього). `PServiceEventReadRepository` — у `Application/Queries/` (бо запити не потребують домену, але потребують контракту читання).

**Переваги розділення**:
- Read repository можна оптимізувати незалежно (наприклад, додати SQL `JOIN` або кеш) без ризику зламати write-логіку
- Mock для тестів простіший: `MockServiceEventReadRepository` не потребує реалізації `save`/`update`/`delete`
- У майбутньому read side може читати з окремої Read DB (CQRS pattern)

---

## 6. Тести: що змінилося

В лаб. 2 `UseCaseTests.swift` тестував use cases через `MockUserRepository` і `MockServiceRepository`.

В лаб. 3 `CommandTests.swift` тестує Command і Query handlers окремо:

| Що тестується | Лаб. 2 | Лаб. 3 |
|---|---|---|
| Реєстрація | `RegisterUserUseCase.execute(username:passwordHash:)` | `RegisterUserCommandHandler.execute(RegisterUserCommand)` |
| Логін | `LoginUseCase` — повертав `User`, пароль не перевірявся | `LoginUserCommandHandler` — перевіряє `Bcrypt.verify`, повертає `UUID` |
| Читання подій | `GetEventsUseCase` → `[ServiceEvent]` | `GetAllEventsQueryHandler` → `[ServiceEventReadModel]` |
| Read mock | відсутній | `MockServiceEventReadRepository` |

**Критичний фікс, виявлений при написанні тестів**: в лаб. 2 `LoginUseCase` повертав `User` без перевірки пароля — перевірка була в контролері (`Bcrypt.verify` в `AuthController`). В лаб. 3 `LoginUserCommandHandler` самостійно верифікує пароль, тому контролер просто отримує `UUID`. Логіка автентифікації інкапсульована в Application шарі.

---

## 7. Недоліки та ускладнення CQS

### Більше файлів
Замість 7 use cases тепер: 10 command-файлів + 6 query-файлів + read repository протокол + read model + read repository реалізація. Кількість файлів у Application та Infrastructure зросла.

### POST/PUT повертає дані через два кроки
Після `CreateServiceEventCommandHandler` контролер окремо викликає `GetEventByIDQueryHandler`, щоб отримати дані для відповіді. Два round-trip до коду репозиторію (але один до БД, якщо реалізація кешує).

### Дублювання запитів у PServiceRepository
`findByID` присутній і в `PServiceRepository` (для командного update/delete), і в `PServiceEventReadRepository`. Логічно різні методи (повертають різні типи), але схожі по суті.

### Для простого CRUD надмірно
CQS дає найбільший ефект при складних системах з різним навантаженням на читання і запис. Для CarService — навчальна мета виправдовує ускладнення.

---

## 8. Ключові висновки

1. **CQS покращує читабельність**: метод, який лише читає, гарантовано не має сайд-ефектів. Метод, який пише, не повертає бізнес-дані.

2. **Read Model скорочує шлях даних**: GET не потребує доменних об'єктів. `ServiceEventEntity → ServiceEventReadModel` — без `Money`, `Mileage`, `ServiceEvent`.

3. **Тести простіші**: `MockServiceEventReadRepository` реалізує лише 2 методи, не 5. Командні тести не знають про читання, query тести не знають про запис.

4. **Безпека покращилась**: перевірка пароля переміщена з контролера в `LoginUserCommandHandler`. Application шар тепер несе повну відповідальність за автентифікацію.

5. **Підготовка до CQRS**: якщо в майбутньому виникне потреба у виділеній Read DB або денормалізованих read-моделях — архітектура вже готова до цього кроку без кардинальних змін.
