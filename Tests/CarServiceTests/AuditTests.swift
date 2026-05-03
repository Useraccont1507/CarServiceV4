@testable import CarService
import CarServiceAudit
import Testing
import Foundation

// MARK: - Mocks

enum AuditTestError: Error { case failed }

final class MockAuditService: PAuditService, @unchecked Sendable {
    var loggedRecords: [AuditRecord] = []
    var shouldThrow = false

    func log(_ record: AuditRecord) async throws {
        if shouldThrow { throw AuditTestError.failed }
        loggedRecords.append(record)
    }
}

final class MockEventBus: PEventBus, @unchecked Sendable {
    var publishedEvents: [any PIntegrationEvent] = []
    private var handlers: [String: [(any PIntegrationEvent) async -> Void]] = [:]

    // Одразу викликає підписників синхронно — детермінований для тестів
    func subscribe<E: PIntegrationEvent>(_ type: E.Type, handler: @Sendable @escaping (E) async -> Void) async {
        let key = String(describing: type)
        let wrapped: (any PIntegrationEvent) async -> Void = { event in
            guard let typed = event as? E else { return }
            await handler(typed)
        }
        handlers[key, default: []].append(wrapped)
    }

    func publish(_ event: any PIntegrationEvent) async {
        publishedEvents.append(event)
        let key = String(describing: Swift.type(of: event))
        guard let eventHandlers = handlers[key] else { return }
        for handler in eventHandlers { await handler(event) }
    }
}

// MARK: - Sync: CreateServiceEventCommandHandler

@Suite("Sync audit — CreateServiceEventCommandHandler")
struct SyncAuditCreateTests {
    @Test("Audit log викликається після збереження")
    func auditCalledAfterCreate() async throws {
        let repo = MockServiceRepository()
        let audit = MockAuditService()
        let userID = UUID()
        let command = CreateServiceEventCommand(
            userID: userID, type: "service", title: "Oil change",
            amount: 500, mileage: 100000, carName: "Audi A4", note: nil
        )
        _ = try await CreateServiceEventCommandHandler.execute(command, repo: repo, auditService: audit)
        #expect(audit.loggedRecords.count == 1)
        #expect(audit.loggedRecords[0].action == .created)
        #expect(audit.loggedRecords[0].userID == userID)
    }

    @Test("Збій аудиту не ламає основну операцію")
    func auditFailureDoesNotFailCreate() async throws {
        let repo = MockServiceRepository()
        let audit = MockAuditService()
        audit.shouldThrow = true
        let command = CreateServiceEventCommand(
            userID: UUID(), type: "fuel", title: "Fuel",
            amount: 100, mileage: 5000, carName: "BMW", note: nil
        )
        // команда має завершитись успішно, незважаючи на збій аудиту
        let eventID = try await CreateServiceEventCommandHandler.execute(command, repo: repo, auditService: audit)
        #expect(repo.events.count == 1)
        #expect(repo.events[0].id == eventID)
    }
}

// MARK: - Sync: UpdateServiceEventCommandHandler

@Suite("Sync audit — UpdateServiceEventCommandHandler")
struct SyncAuditUpdateTests {
    @Test("Audit log викликається після оновлення")
    func auditCalledAfterUpdate() async throws {
        let repo = MockServiceRepository()
        let audit = MockAuditService()
        let userID = UUID()
        let createCmd = CreateServiceEventCommand(
            userID: userID, type: "repair", title: "Brakes",
            amount: 1200, mileage: 80000, carName: "BMW", note: nil
        )
        let eventID = try await CreateServiceEventCommandHandler.execute(createCmd, repo: repo)
        let updateCmd = UpdateServiceEventCommand(
            eventID: eventID, userID: userID,
            type: nil, title: "Brakes updated", amount: nil,
            mileage: nil, carName: nil, note: nil
        )
        try await UpdateServiceEventCommandHandler.execute(updateCmd, repo: repo, auditService: audit)
        #expect(audit.loggedRecords.count == 1)
        #expect(audit.loggedRecords[0].action == .updated)
        #expect(audit.loggedRecords[0].entityID == eventID)
    }

    @Test("Збій аудиту не ламає оновлення")
    func auditFailureDoesNotFailUpdate() async throws {
        let repo = MockServiceRepository()
        let audit = MockAuditService()
        audit.shouldThrow = true
        let userID = UUID()
        let createCmd = CreateServiceEventCommand(
            userID: userID, type: "service", title: "Oil",
            amount: 300, mileage: 50000, carName: "Car", note: nil
        )
        let eventID = try await CreateServiceEventCommandHandler.execute(createCmd, repo: repo)
        let updateCmd = UpdateServiceEventCommand(
            eventID: eventID, userID: userID,
            type: nil, title: "Oil updated", amount: nil,
            mileage: nil, carName: nil, note: nil
        )
        // не кидає помилку навіть якщо аудит падає
        try await UpdateServiceEventCommandHandler.execute(updateCmd, repo: repo, auditService: audit)
        #expect(repo.events[0].title == "Oil updated")
    }
}

// MARK: - Sync: DeleteServiceEventCommandHandler

@Suite("Sync audit — DeleteServiceEventCommandHandler")
struct SyncAuditDeleteTests {
    @Test("Audit log викликається після видалення")
    func auditCalledAfterDelete() async throws {
        let repo = MockServiceRepository()
        let audit = MockAuditService()
        let userID = UUID()
        let createCmd = CreateServiceEventCommand(
            userID: userID, type: "other", title: "Wash",
            amount: 50, mileage: 10000, carName: "Seat", note: nil
        )
        let eventID = try await CreateServiceEventCommandHandler.execute(createCmd, repo: repo)
        let deleteCmd = DeleteServiceEventCommand(eventID: eventID, userID: userID)
        try await DeleteServiceEventCommandHandler.execute(deleteCmd, repo: repo, auditService: audit)
        #expect(audit.loggedRecords.count == 1)
        #expect(audit.loggedRecords[0].action == .deleted)
        #expect(audit.loggedRecords[0].entityID == eventID)
    }

    @Test("Збій аудиту не ламає видалення")
    func auditFailureDoesNotFailDelete() async throws {
        let repo = MockServiceRepository()
        let audit = MockAuditService()
        audit.shouldThrow = true
        let userID = UUID()
        let createCmd = CreateServiceEventCommand(
            userID: userID, type: "fuel", title: "Fuel",
            amount: 100, mileage: 5000, carName: "Car", note: nil
        )
        let eventID = try await CreateServiceEventCommandHandler.execute(createCmd, repo: repo)
        let deleteCmd = DeleteServiceEventCommand(eventID: eventID, userID: userID)
        try await DeleteServiceEventCommandHandler.execute(deleteCmd, repo: repo, auditService: audit)
        #expect(repo.events.isEmpty)
    }
}

// MARK: - Async: Event publishing

@Suite("Async — публікація подій")
struct AsyncEventPublishingTests {
    @Test("Create публікує ServiceEventCreated")
    func createPublishesEvent() async throws {
        let repo = MockServiceRepository()
        let bus = MockEventBus()
        let userID = UUID()
        let command = CreateServiceEventCommand(
            userID: userID, type: "service", title: "Oil change",
            amount: 500, mileage: 100000, carName: "Audi A4", note: nil
        )
        _ = try await CreateServiceEventCommandHandler.execute(command, repo: repo, eventBus: bus)
        #expect(bus.publishedEvents.count == 1)
        let event = try #require(bus.publishedEvents[0] as? ServiceEventCreated)
        #expect(event.userID == userID)
        #expect(event.type == "service")
    }

    @Test("Update публікує ServiceEventUpdated")
    func updatePublishesEvent() async throws {
        let repo = MockServiceRepository()
        let bus = MockEventBus()
        let userID = UUID()
        let createCmd = CreateServiceEventCommand(
            userID: userID, type: "repair", title: "Brakes",
            amount: 1200, mileage: 80000, carName: "BMW", note: nil
        )
        let eventID = try await CreateServiceEventCommandHandler.execute(createCmd, repo: repo)
        let updateCmd = UpdateServiceEventCommand(
            eventID: eventID, userID: userID,
            type: nil, title: nil, amount: 1500,
            mileage: nil, carName: nil, note: nil
        )
        try await UpdateServiceEventCommandHandler.execute(updateCmd, repo: repo, eventBus: bus)
        #expect(bus.publishedEvents.count == 1)
        let event = try #require(bus.publishedEvents[0] as? ServiceEventUpdated)
        #expect(event.eventID == eventID)
        #expect(event.userID == userID)
    }

    @Test("Delete публікує ServiceEventDeleted")
    func deletePublishesEvent() async throws {
        let repo = MockServiceRepository()
        let bus = MockEventBus()
        let userID = UUID()
        let createCmd = CreateServiceEventCommand(
            userID: userID, type: "fuel", title: "Fuel",
            amount: 100, mileage: 5000, carName: "Car", note: nil
        )
        let eventID = try await CreateServiceEventCommandHandler.execute(createCmd, repo: repo)
        let deleteCmd = DeleteServiceEventCommand(eventID: eventID, userID: userID)
        try await DeleteServiceEventCommandHandler.execute(deleteCmd, repo: repo, eventBus: bus)
        #expect(bus.publishedEvents.count == 1)
        let event = try #require(bus.publishedEvents[0] as? ServiceEventDeleted)
        #expect(event.eventID == eventID)
        #expect(event.userID == userID)
    }
}

// MARK: - AuditEventHandler

@Suite("AuditEventHandler — підписник")
struct AuditEventHandlerTests {
    @Test("Обробляє ServiceEventCreated → audit .created")
    func handlesCreated() async throws {
        let bus = MockEventBus()
        let audit = MockAuditService()
        await AuditEventHandler(auditService: audit).register(on: bus)

        let userID = UUID()
        let eventID = UUID()
        await bus.publish(ServiceEventCreated(
            eventID: eventID, userID: userID,
            type: "service", title: "Oil change", amount: 500
        ))
        #expect(audit.loggedRecords.count == 1)
        #expect(audit.loggedRecords[0].action == .created)
        #expect(audit.loggedRecords[0].userID == userID)
        #expect(audit.loggedRecords[0].entityID == eventID)
    }

    @Test("Обробляє ServiceEventUpdated → audit .updated")
    func handlesUpdated() async throws {
        let bus = MockEventBus()
        let audit = MockAuditService()
        await AuditEventHandler(auditService: audit).register(on: bus)

        let eventID = UUID()
        await bus.publish(ServiceEventUpdated(eventID: eventID, userID: UUID()))
        #expect(audit.loggedRecords.count == 1)
        #expect(audit.loggedRecords[0].action == .updated)
        #expect(audit.loggedRecords[0].entityID == eventID)
    }

    @Test("Обробляє ServiceEventDeleted → audit .deleted")
    func handlesDeleted() async throws {
        let bus = MockEventBus()
        let audit = MockAuditService()
        await AuditEventHandler(auditService: audit).register(on: bus)

        let eventID = UUID()
        await bus.publish(ServiceEventDeleted(eventID: eventID, userID: UUID()))
        #expect(audit.loggedRecords.count == 1)
        #expect(audit.loggedRecords[0].action == .deleted)
        #expect(audit.loggedRecords[0].entityID == eventID)
    }

    @Test("Подія без підписника — нічого не відбувається")
    func unknownEventIgnored() async throws {
        let bus = MockEventBus()
        let audit = MockAuditService()
        await AuditEventHandler(auditService: audit).register(on: bus)

        // публікуємо ServiceEventCreated але без підписника на Deleted —
        // логів для deleted не має бути
        await bus.publish(ServiceEventCreated(
            eventID: UUID(), userID: UUID(),
            type: "other", title: "Test", amount: 0
        ))
        let deletedLogs = audit.loggedRecords.filter { $0.action == .deleted }
        #expect(deletedLogs.isEmpty)
    }
}
