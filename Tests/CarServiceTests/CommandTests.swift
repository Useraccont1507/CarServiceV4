@testable import CarService
import Testing
import Foundation

// MARK: - Mock read repository

final class MockServiceEventReadRepository: PServiceEventReadRepository, @unchecked Sendable {
    var models: [ServiceEventReadModel] = []

    func findAll(forUserID userID: UUID) async throws -> [ServiceEventReadModel] {
        models.filter { $0.userID == userID }
    }

    func findByID(_ id: UUID, userID: UUID) async throws -> ServiceEventReadModel? {
        models.first { $0.id == id && $0.userID == userID }
    }
}

// MARK: - RegisterUserCommandHandler

@Suite("RegisterUserCommandHandler")
struct RegisterUserCommandHandlerTests {
    @Test("Registers user successfully")
    func registerSuccess() async throws {
        let repo = MockUserRepository()
        let command = RegisterUserCommand(username: "newuser", password: "password123")
        try await RegisterUserCommandHandler.execute(command, repo: repo)
        #expect(repo.users.count == 1)
        #expect(repo.users[0].userName.username == "newuser")
    }

    @Test("Throws usernameAlreadyExists for duplicate")
    func registerDuplicate() async throws {
        let repo = MockUserRepository()
        let first = RegisterUserCommand(username: "john", password: "password123")
        try await RegisterUserCommandHandler.execute(first, repo: repo)
        let second = RegisterUserCommand(username: "john", password: "password456")
        await #expect(throws: DomainErrors.usernameAlreadyExists) {
            try await RegisterUserCommandHandler.execute(second, repo: repo)
        }
    }

    @Test("Throws usernameTooShort for short name")
    func registerShortUsername() async throws {
        let repo = MockUserRepository()
        let command = RegisterUserCommand(username: "ab", password: "password123")
        await #expect(throws: DomainErrors.usernameTooShort) {
            try await RegisterUserCommandHandler.execute(command, repo: repo)
        }
    }

    @Test("Throws passwordTooShort for short password")
    func registerShortPassword() async throws {
        let repo = MockUserRepository()
        let command = RegisterUserCommand(username: "validuser", password: "short")
        await #expect(throws: DomainErrors.passwordTooShort) {
            try await RegisterUserCommandHandler.execute(command, repo: repo)
        }
    }
}

// MARK: - LoginUserCommandHandler

@Suite("LoginUserCommandHandler")
struct LoginUserCommandHandlerTests {
    @Test("Returns userID for valid credentials")
    func loginSuccess() async throws {
        let repo = MockUserRepository()
        let register = RegisterUserCommand(username: "testuser", password: "password123")
        try await RegisterUserCommandHandler.execute(register, repo: repo)

        let login = LoginUserCommand(username: "testuser", password: "password123")
        let userID = try await LoginUserCommandHandler.execute(login, repo: repo)
        #expect(userID == repo.users[0].id)
    }

    @Test("Throws invalidCredentials for unknown user")
    func loginUnknown() async throws {
        let repo = MockUserRepository()
        let command = LoginUserCommand(username: "nobody", password: "password123")
        await #expect(throws: DomainErrors.invalidCredentials) {
            try await LoginUserCommandHandler.execute(command, repo: repo)
        }
    }

    @Test("Throws invalidCredentials for wrong password")
    func loginWrongPassword() async throws {
        let repo = MockUserRepository()
        let register = RegisterUserCommand(username: "testuser", password: "password123")
        try await RegisterUserCommandHandler.execute(register, repo: repo)

        let login = LoginUserCommand(username: "testuser", password: "wrongpassword")
        await #expect(throws: DomainErrors.invalidCredentials) {
            try await LoginUserCommandHandler.execute(login, repo: repo)
        }
    }
}

// MARK: - CreateServiceEventCommandHandler

@Suite("CreateServiceEventCommandHandler")
struct CreateServiceEventCommandHandlerTests {
    @Test("Creates event and returns UUID")
    func createSuccess() async throws {
        let repo = MockServiceRepository()
        let userID = UUID()
        let command = CreateServiceEventCommand(
            userID: userID, type: "service",
            title: "Oil change", amount: 500,
            mileage: 100000, carName: "Audi A4", note: nil
        )
        let eventID = try await CreateServiceEventCommandHandler.execute(command, repo: repo)
        #expect(repo.events.count == 1)
        #expect(repo.events[0].id == eventID)
        #expect(repo.events[0].title == "Oil change")
    }

    @Test("Throws emptyTitle")
    func emptyTitle() async throws {
        let repo = MockServiceRepository()
        let command = CreateServiceEventCommand(
            userID: UUID(), type: "fuel",
            title: "", amount: 100,
            mileage: 1000, carName: "Car", note: nil
        )
        await #expect(throws: DomainErrors.emptyTitle) {
            try await CreateServiceEventCommandHandler.execute(command, repo: repo)
        }
    }

    @Test("Throws negativeAmount")
    func negativeAmount() async throws {
        let repo = MockServiceRepository()
        let command = CreateServiceEventCommand(
            userID: UUID(), type: "fuel",
            title: "Fuel", amount: -10,
            mileage: 1000, carName: "Car", note: nil
        )
        await #expect(throws: DomainErrors.negativeAmount) {
            try await CreateServiceEventCommandHandler.execute(command, repo: repo)
        }
    }

    @Test("Throws unknownEventType for invalid type")
    func unknownType() async throws {
        let repo = MockServiceRepository()
        let command = CreateServiceEventCommand(
            userID: UUID(), type: "flying",
            title: "Test", amount: 100,
            mileage: 1000, carName: "Car", note: nil
        )
        await #expect(throws: DomainErrors.unknownEventType) {
            try await CreateServiceEventCommandHandler.execute(command, repo: repo)
        }
    }
}

// MARK: - UpdateServiceEventCommandHandler

@Suite("UpdateServiceEventCommandHandler")
struct UpdateServiceEventCommandHandlerTests {
    @Test("Updates only provided fields")
    func partialUpdate() async throws {
        let writeRepo = MockServiceRepository()
        let userID = UUID()
        let createCmd = CreateServiceEventCommand(
            userID: userID, type: "service",
            title: "Oil change", amount: 500,
            mileage: 100000, carName: "Audi A4", note: nil
        )
        let eventID = try await CreateServiceEventCommandHandler.execute(createCmd, repo: writeRepo)

        let updateCmd = UpdateServiceEventCommand(
            eventID: eventID, userID: userID,
            type: nil, title: nil, amount: 750,
            mileage: nil, carName: nil, note: "Updated note"
        )
        try await UpdateServiceEventCommandHandler.execute(updateCmd, repo: writeRepo)
        let updated = writeRepo.events.first { $0.id == eventID }!
        #expect(updated.title == "Oil change")
        #expect(updated.amount.getAmountInDouble() == 750)
        #expect(updated.note == "Updated note")
    }

    @Test("Throws eventNotFound for wrong ID")
    func notFound() async throws {
        let repo = MockServiceRepository()
        let command = UpdateServiceEventCommand(
            eventID: UUID(), userID: UUID(),
            type: nil, title: "New", amount: nil,
            mileage: nil, carName: nil, note: nil
        )
        await #expect(throws: DomainErrors.eventNotFound) {
            try await UpdateServiceEventCommandHandler.execute(command, repo: repo)
        }
    }

    @Test("Throws emptyTitle for blank title")
    func emptyTitle() async throws {
        let writeRepo = MockServiceRepository()
        let userID = UUID()
        let createCmd = CreateServiceEventCommand(
            userID: userID, type: "repair",
            title: "Brakes", amount: 1200,
            mileage: 80000, carName: "BMW", note: nil
        )
        let eventID = try await CreateServiceEventCommandHandler.execute(createCmd, repo: writeRepo)
        let updateCmd = UpdateServiceEventCommand(
            eventID: eventID, userID: userID,
            type: nil, title: "   ", amount: nil,
            mileage: nil, carName: nil, note: nil
        )
        await #expect(throws: DomainErrors.emptyTitle) {
            try await UpdateServiceEventCommandHandler.execute(updateCmd, repo: writeRepo)
        }
    }
}

// MARK: - DeleteServiceEventCommandHandler

@Suite("DeleteServiceEventCommandHandler")
struct DeleteServiceEventCommandHandlerTests {
    @Test("Deletes event from repository")
    func deleteSuccess() async throws {
        let repo = MockServiceRepository()
        let userID = UUID()
        let createCmd = CreateServiceEventCommand(
            userID: userID, type: "repair",
            title: "Brakes", amount: 1200,
            mileage: 80000, carName: "BMW", note: nil
        )
        let eventID = try await CreateServiceEventCommandHandler.execute(createCmd, repo: repo)
        let deleteCmd = DeleteServiceEventCommand(eventID: eventID, userID: userID)
        try await DeleteServiceEventCommandHandler.execute(deleteCmd, repo: repo)
        #expect(repo.events.isEmpty)
    }

    @Test("Throws eventNotFound for wrong ID")
    func notFound() async throws {
        let repo = MockServiceRepository()
        let command = DeleteServiceEventCommand(eventID: UUID(), userID: UUID())
        await #expect(throws: DomainErrors.eventNotFound) {
            try await DeleteServiceEventCommandHandler.execute(command, repo: repo)
        }
    }
}

// MARK: - Query Handlers

@Suite("GetAllEventsQueryHandler")
struct GetAllEventsQueryHandlerTests {
    @Test("Returns only events for given userID")
    func filterByUser() async throws {
        let readRepo = MockServiceEventReadRepository()
        let user1 = UUID()
        let user2 = UUID()
        readRepo.models = [
            ServiceEventReadModel(id: UUID(), userID: user1, type: "service",
                title: "A", amount: 100, mileage: 1000,
                createdAt: Date(), carName: "Car", note: nil),
            ServiceEventReadModel(id: UUID(), userID: user2, type: "fuel",
                title: "B", amount: 50, mileage: 2000,
                createdAt: Date(), carName: "Truck", note: nil)
        ]
        let models = try await GetAllEventsQueryHandler.handle(
            GetAllEventsQuery(userID: user1), readRepo: readRepo
        )
        #expect(models.count == 1)
        #expect(models[0].title == "A")
    }
}

@Suite("GetEventByIDQueryHandler")
struct GetEventByIDQueryHandlerTests {
    @Test("Returns model for valid ID")
    func findSuccess() async throws {
        let readRepo = MockServiceEventReadRepository()
        let userID = UUID()
        let eventID = UUID()
        readRepo.models = [
            ServiceEventReadModel(id: eventID, userID: userID, type: "repair",
                title: "Brakes", amount: 1200, mileage: 80000,
                createdAt: Date(), carName: "BMW", note: nil)
        ]
        let model = try await GetEventByIDQueryHandler.handle(
            GetEventByIDQuery(eventID: eventID, userID: userID), readRepo: readRepo
        )
        #expect(model.title == "Brakes")
        #expect(model.id == eventID)
    }

    @Test("Throws eventNotFound for unknown ID")
    func notFound() async throws {
        let readRepo = MockServiceEventReadRepository()
        await #expect(throws: DomainErrors.eventNotFound) {
            try await GetEventByIDQueryHandler.handle(
                GetEventByIDQuery(eventID: UUID(), userID: UUID()), readRepo: readRepo
            )
        }
    }
}
