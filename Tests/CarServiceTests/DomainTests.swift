@testable import CarService
import Testing
import Foundation

// MARK: - Mock repositories

final class MockUserRepository: PUserRepository, @unchecked Sendable {
    var users: [User] = []

    func findByUsername(_ username: String) async throws -> User? {
        users.first { $0.userName.username == username }
    }

    func save(_ user: User) async throws {
        users.append(user)
    }
}

final class MockServiceRepository: PServiceRepository, @unchecked Sendable {
    var events: [ServiceEvent] = []

    func findAll(forUserID userID: UUID) async throws -> [ServiceEvent] {
        events.filter { $0.userId == userID }
    }

    func findByID(_ id: UUID, userID: UUID) async throws -> ServiceEvent? {
        events.first { $0.id == id && $0.userId == userID }
    }

    func save(_ event: ServiceEvent) async throws {
        events.append(event)
    }

    func update(_ event: ServiceEvent) async throws {
        if let index = events.firstIndex(where: { $0.id == event.id }) {
            events[index] = event
        }
    }

    func delete(id: UUID, userID: UUID) async throws {
        events.removeAll { $0.id == id && $0.userId == userID }
    }
}

// MARK: - Value Object tests

@Suite("Money")
struct MoneyTests {
    @Test("Valid amount stores in cents")
    func validAmount() throws {
        let money = try Money(amount: 25.50)
        #expect(money.getAmountInDouble() == 25.50)
    }

    @Test("Zero is valid")
    func zero() throws {
        let money = try Money(amount: 0)
        #expect(money.getAmountInDouble() == 0)
    }

    @Test("Negative throws negativeAmount")
    func negative() throws {
        #expect(throws: DomainErrors.negativeAmount) {
            try Money(amount: -1)
        }
    }

    @Test("Equality by value")
    func equality() throws {
        let a = try Money(amount: 100)
        let b = try Money(amount: 100)
        #expect(a == b)
    }
}

@Suite("Mileage")
struct MileageTests {
    @Test("Valid mileage")
    func valid() throws {
        let m = try Mileage(mileage: 50000)
        #expect(m.mileage == 50000)
    }

    @Test("Zero is valid")
    func zero() throws {
        let m = try Mileage(mileage: 0)
        #expect(m.mileage == 0)
    }

    @Test("Negative throws negativeMileage")
    func negative() throws {
        #expect(throws: DomainErrors.negativeMileage) {
            try Mileage(mileage: -1)
        }
    }
}

@Suite("Username")
struct UsernameTests {
    @Test("Valid username")
    func valid() throws {
        let u = try Username(username: "john")
        #expect(u.username == "john")
    }

    @Test("Exactly 3 chars is valid")
    func threeChars() throws {
        let u = try Username(username: "abc")
        #expect(u.username == "abc")
    }

    @Test("2 chars throws usernameTooShort")
    func twoChars() throws {
        #expect(throws: DomainErrors.usernameTooShort) {
            try Username(username: "ab")
        }
    }

    @Test("Empty throws usernameTooShort")
    func empty() throws {
        #expect(throws: DomainErrors.usernameTooShort) {
            try Username(username: "")
        }
    }
}

// MARK: - Factory tests

@Suite("UserFactory")
struct UserFactoryTests {
    @Test("Creates user with valid data")
    func createValid() async throws {
        let repo = MockUserRepository()
        let user = try await UserFactory.create(
            username: "testuser",
            passwordHash: "hash",
            repository: repo
        )
        #expect(user.userName.username == "testuser")
        #expect(user.passHash == "hash")
    }

    @Test("Throws usernameAlreadyExists for duplicate")
    func duplicate() async throws {
        let repo = MockUserRepository()
        // Factory лише створює — зберігаємо вручну щоб другий виклик побачив існуючого юзера
        let user = try await UserFactory.create(username: "john", passwordHash: "h1", repository: repo)
        try await repo.save(user)

        await #expect(throws: DomainErrors.usernameAlreadyExists) {
            try await UserFactory.create(username: "john", passwordHash: "h2", repository: repo)
        }
    }

    @Test("Throws usernameTooShort for short name")
    func shortName() async throws {
        let repo = MockUserRepository()
        await #expect(throws: DomainErrors.usernameTooShort) {
            try await UserFactory.create(username: "ab", passwordHash: "hash", repository: repo)
        }
    }
}

@Suite("ServiceFactory")
struct ServiceFactoryTests {
    @Test("Creates event with valid data")
    func createValid() throws {
        let event = try ServiceFactory.createServiceEvent(
            userID: UUID(),
            eventType: .service,
            title: "Oil change",
            amount: 500,
            mileage: 100000,
            carName: "Audi A4",
            note: nil
        )
        #expect(event.title == "Oil change")
        #expect(event.amount.getAmountInDouble() == 500)
        #expect(event.mileage.mileage == 100000)
    }

    @Test("Throws emptyTitle for blank title")
    func emptyTitle() throws {
        #expect(throws: DomainErrors.emptyTitle) {
            try ServiceFactory.createServiceEvent(
                userID: UUID(), eventType: .fuel,
                title: "", amount: 100, mileage: 1000, carName: "Car", note: nil
            )
        }
    }

    @Test("Throws negativeAmount for negative amount")
    func negativeAmount() throws {
        #expect(throws: DomainErrors.negativeAmount) {
            try ServiceFactory.createServiceEvent(
                userID: UUID(), eventType: .fuel,
                title: "Fuel", amount: -50, mileage: 1000, carName: "Car", note: nil
            )
        }
    }

    @Test("Throws negativeMileage for negative mileage")
    func negativeMileage() throws {
        #expect(throws: DomainErrors.negativeMileage) {
            try ServiceFactory.createServiceEvent(
                userID: UUID(), eventType: .fuel,
                title: "Fuel", amount: 100, mileage: -1, carName: "Car", note: nil
            )
        }
    }

    @Test("Throws emptyCarName for blank car name")
    func emptyCarName() throws {
        #expect(throws: DomainErrors.emptyCarName) {
            try ServiceFactory.createServiceEvent(
                userID: UUID(), eventType: .service,
                title: "Oil", amount: 100, mileage: 1000, carName: "", note: nil
            )
        }
    }
}
