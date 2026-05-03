@testable import CarService
import VaporTesting
import Testing
import Fluent

// MARK: - Request helpers

private struct RegisterRequest: Content {
    var username: String
    var password: String
}

private struct LoginRequest: Content {
    var username: String
    var password: String
}

private struct CreateEventRequest: Content {
    var type: String
    var title: String
    var amount: Double
    var mileage: Int
    var carName: String
    var note: String?
}

private struct UpdateEventRequest: Content {
    var title: String?
    var amount: Double?
    var mileage: Int?
    var type: String?
    var carName: String?
    var note: String?
}

// MARK: - Test suite

@Suite("CarService API Tests", .serialized)
struct CarServiceTests {

    // MARK: - Helpers

    private func withApp(_ test: (Application) async throws -> Void) async throws {
        let app = try await Application.make(.testing)
        do {
            try await configure(app)
            try await app.autoMigrate()
            try await test(app)
            try await app.autoRevert()
        } catch {
            try? await app.autoRevert()
            try await app.asyncShutdown()
            throw error
        }
        try await app.asyncShutdown()
    }

    private func registerUser(
        _ app: Application,
        username: String = "testuser",
        password: String = "password123"
    ) async throws {
        try await app.testing().test(
            .POST, "auth/register",
            beforeRequest: { req in
                try req.content.encode(RegisterRequest(username: username, password: password))
            },
            afterResponse: { _ async in }
        )
    }

    private func loginUser(
        _ app: Application,
        username: String = "testuser",
        password: String = "password123"
    ) async throws -> String {
        var token = ""
        try await app.testing().test(
            .POST, "auth/login",
            beforeRequest: { req in
                try req.content.encode(LoginRequest(username: username, password: password))
            },
            afterResponse: { res async throws in
                let body = try res.content.decode(LoginResponseDTO.self)
                token = body.accessToken
            }
        )
        return token
    }

    private func createEvent(
        _ app: Application,
        token: String,
        title: String = "Oil change",
        type: String = "service",
        amount: Double = 2500.0,
        mileage: Int = 125000,
        carName: String = "Audi A4",
        note: String? = nil
    ) async throws -> String {
        var eventID = ""
        try await app.testing().test(
            .POST, "api/events",
            beforeRequest: { req in
                req.headers.bearerAuthorization = .init(token: token)
                try req.content.encode(CreateEventRequest(
                    type: type, title: title, amount: amount,
                    mileage: mileage, carName: carName, note: note
                ))
            },
            afterResponse: { res async throws in
                let event = try res.content.decode(ServiceEventResponseDTO.self)
                eventID = event.id.uuidString
            }
        )
        return eventID
    }

    // MARK: - Auth: Register

    @Test("Register — success returns 201")
    func registerSuccess() async throws {
        try await withApp { app in
            try await app.testing().test(
                .POST, "auth/register",
                beforeRequest: { req in
                    try req.content.encode(RegisterRequest(username: "john", password: "secret123"))
                },
                afterResponse: { res async in
                    #expect(res.status == .created)
                }
            )
        }
    }

    @Test("Register — username too short returns 400")
    func registerUsernameTooShort() async throws {
        try await withApp { app in
            try await app.testing().test(
                .POST, "auth/register",
                beforeRequest: { req in
                    try req.content.encode(RegisterRequest(username: "ab", password: "secret123"))
                },
                afterResponse: { res async in
                    #expect(res.status == .badRequest)
                }
            )
        }
    }

    @Test("Register — password too short returns 400")
    func registerPasswordTooShort() async throws {
        try await withApp { app in
            try await app.testing().test(
                .POST, "auth/register",
                beforeRequest: { req in
                    try req.content.encode(RegisterRequest(username: "john", password: "short"))
                },
                afterResponse: { res async in
                    #expect(res.status == .badRequest)
                }
            )
        }
    }

    @Test("Register — duplicate username returns 409")
    func registerDuplicate() async throws {
        try await withApp { app in
            try await registerUser(app, username: "john")
            try await app.testing().test(
                .POST, "auth/register",
                beforeRequest: { req in
                    try req.content.encode(RegisterRequest(username: "john", password: "password123"))
                },
                afterResponse: { res async in
                    #expect(res.status == .conflict)
                }
            )
        }
    }

    // MARK: - Auth: Login

    @Test("Login — success returns token")
    func loginSuccess() async throws {
        try await withApp { app in
            try await registerUser(app)
            try await app.testing().test(
                .POST, "auth/login",
                beforeRequest: { req in
                    try req.content.encode(LoginRequest(username: "testuser", password: "password123"))
                },
                afterResponse: { res async throws in
                    #expect(res.status == .ok)
                    let body = try res.content.decode(LoginResponseDTO.self)
                    #expect(!body.accessToken.isEmpty)
                }
            )
        }
    }

    @Test("Login — wrong username returns 401")
    func loginWrongUsername() async throws {
        try await withApp { app in
            try await app.testing().test(
                .POST, "auth/login",
                beforeRequest: { req in
                    try req.content.encode(LoginRequest(username: "nobody", password: "password123"))
                },
                afterResponse: { res async in
                    #expect(res.status == .unauthorized)
                }
            )
        }
    }

    @Test("Login — wrong password returns 401")
    func loginWrongPassword() async throws {
        try await withApp { app in
            try await registerUser(app)
            try await app.testing().test(
                .POST, "auth/login",
                beforeRequest: { req in
                    try req.content.encode(LoginRequest(username: "testuser", password: "wrongpass"))
                },
                afterResponse: { res async in
                    #expect(res.status == .unauthorized)
                }
            )
        }
    }

    // MARK: - Events: Auth guard

    @Test("Events — no token returns 401")
    func eventsNoToken() async throws {
        try await withApp { app in
            try await app.testing().test(
                .GET, "api/events",
                afterResponse: { res async in
                    #expect(res.status == .unauthorized)
                }
            )
        }
    }

    // MARK: - Events: Create

    @Test("Create event — success returns 201 with correct data")
    func createEventSuccess() async throws {
        try await withApp { app in
            try await registerUser(app)
            let token = try await loginUser(app)

            try await app.testing().test(
                .POST, "api/events",
                beforeRequest: { req in
                    req.headers.bearerAuthorization = .init(token: token)
                    try req.content.encode(CreateEventRequest(
                        type: "service", title: "Oil change",
                        amount: 2500.0, mileage: 125000,
                        carName: "Audi A4", note: "VAG 0W-30"
                    ))
                },
                afterResponse: { res async throws in
                    #expect(res.status == .created)
                    let event = try res.content.decode(ServiceEventResponseDTO.self)
                    #expect(event.title == "Oil change")
                    #expect(event.amount == 2500.0)
                    #expect(event.mileage == 125000)
                    #expect(event.type == "service")
                    #expect(event.note == "VAG 0W-30")
                }
            )
        }
    }

    @Test("Create event — negative amount returns 400")
    func createEventNegativeAmount() async throws {
        try await withApp { app in
            try await registerUser(app)
            let token = try await loginUser(app)
            try await app.testing().test(
                .POST, "api/events",
                beforeRequest: { req in
                    req.headers.bearerAuthorization = .init(token: token)
                    try req.content.encode(CreateEventRequest(
                        type: "fuel", title: "Fuel", amount: -100.0, mileage: 1000, carName: "Car"
                    ))
                },
                afterResponse: { res async in
                    #expect(res.status == .badRequest)
                }
            )
        }
    }

    @Test("Create event — negative mileage returns 400")
    func createEventNegativeMileage() async throws {
        try await withApp { app in
            try await registerUser(app)
            let token = try await loginUser(app)
            try await app.testing().test(
                .POST, "api/events",
                beforeRequest: { req in
                    req.headers.bearerAuthorization = .init(token: token)
                    try req.content.encode(CreateEventRequest(
                        type: "fuel", title: "Fuel", amount: 500.0, mileage: -1, carName: "Car"
                    ))
                },
                afterResponse: { res async in
                    #expect(res.status == .badRequest)
                }
            )
        }
    }

    @Test("Create event — empty title returns 400")
    func createEventEmptyTitle() async throws {
        try await withApp { app in
            try await registerUser(app)
            let token = try await loginUser(app)
            try await app.testing().test(
                .POST, "api/events",
                beforeRequest: { req in
                    req.headers.bearerAuthorization = .init(token: token)
                    try req.content.encode(CreateEventRequest(
                        type: "repair", title: "", amount: 1000.0, mileage: 50000, carName: "Car"
                    ))
                },
                afterResponse: { res async in
                    #expect(res.status == .badRequest)
                }
            )
        }
    }

    @Test("Create event — invalid type returns 400")
    func createEventInvalidType() async throws {
        try await withApp { app in
            try await registerUser(app)
            let token = try await loginUser(app)
            try await app.testing().test(
                .POST, "api/events",
                beforeRequest: { req in
                    req.headers.bearerAuthorization = .init(token: token)
                    try req.content.encode(CreateEventRequest(
                        type: "invalid", title: "Test", amount: 100.0, mileage: 1000, carName: "Car"
                    ))
                },
                afterResponse: { res async in
                    #expect(res.status == .badRequest)
                }
            )
        }
    }

    // MARK: - Events: Read

    @Test("Get all events — returns only own events")
    func getAllEventsOwnership() async throws {
        try await withApp { app in
            try await registerUser(app, username: "user1")
            try await registerUser(app, username: "user2")
            let token1 = try await loginUser(app, username: "user1")
            let token2 = try await loginUser(app, username: "user2")

            _ = try await createEvent(app, token: token1, title: "Event A")
            _ = try await createEvent(app, token: token1, title: "Event B")
            _ = try await createEvent(app, token: token2, title: "Event C")

            try await app.testing().test(
                .GET, "api/events",
                beforeRequest: { req in
                    req.headers.bearerAuthorization = .init(token: token1)
                },
                afterResponse: { res async throws in
                    #expect(res.status == .ok)
                    let events = try res.content.decode([ServiceEventResponseDTO].self)
                    #expect(events.count == 2)
                }
            )
        }
    }

    @Test("Get event by ID — another user's event returns 404")
    func getEventWrongUser() async throws {
        try await withApp { app in
            try await registerUser(app, username: "owner")
            try await registerUser(app, username: "intruder")
            let ownerToken = try await loginUser(app, username: "owner")
            let intruderToken = try await loginUser(app, username: "intruder")

            let eventID = try await createEvent(app, token: ownerToken, title: "Private")

            try await app.testing().test(
                .GET, "api/events/\(eventID)",
                beforeRequest: { req in
                    req.headers.bearerAuthorization = .init(token: intruderToken)
                },
                afterResponse: { res async in
                    #expect(res.status == .notFound)
                }
            )
        }
    }

    // MARK: - Events: Update

    @Test("Update event — success returns updated data")
    func updateEvent() async throws {
        try await withApp { app in
            try await registerUser(app)
            let token = try await loginUser(app)
            let eventID = try await createEvent(app, token: token, amount: 2000.0)

            try await app.testing().test(
                .PUT, "api/events/\(eventID)",
                beforeRequest: { req in
                    req.headers.bearerAuthorization = .init(token: token)
                    try req.content.encode(UpdateEventRequest(amount: 2800.0, note: "updated"))
                },
                afterResponse: { res async throws in
                    #expect(res.status == .ok)
                    let updated = try res.content.decode(ServiceEventResponseDTO.self)
                    #expect(updated.amount == 2800.0)
                    #expect(updated.note == "updated")
                    #expect(updated.title == "Oil change")
                }
            )
        }
    }

    @Test("Update event — negative amount returns 400")
    func updateEventNegativeAmount() async throws {
        try await withApp { app in
            try await registerUser(app)
            let token = try await loginUser(app)
            let eventID = try await createEvent(app, token: token)

            try await app.testing().test(
                .PUT, "api/events/\(eventID)",
                beforeRequest: { req in
                    req.headers.bearerAuthorization = .init(token: token)
                    try req.content.encode(UpdateEventRequest(amount: -50.0))
                },
                afterResponse: { res async in
                    #expect(res.status == .badRequest)
                }
            )
        }
    }

    // MARK: - Events: Delete

    @Test("Delete event — success returns 204, event no longer accessible")
    func deleteEvent() async throws {
        try await withApp { app in
            try await registerUser(app)
            let token = try await loginUser(app)
            let eventID = try await createEvent(app, token: token)

            try await app.testing().test(
                .DELETE, "api/events/\(eventID)",
                beforeRequest: { req in
                    req.headers.bearerAuthorization = .init(token: token)
                },
                afterResponse: { res async in
                    #expect(res.status == .noContent)
                }
            )

            try await app.testing().test(
                .GET, "api/events/\(eventID)",
                beforeRequest: { req in
                    req.headers.bearerAuthorization = .init(token: token)
                },
                afterResponse: { res async in
                    #expect(res.status == .notFound)
                }
            )
        }
    }

    @Test("Delete event — another user's event returns 404")
    func deleteEventWrongUser() async throws {
        try await withApp { app in
            try await registerUser(app, username: "owner")
            try await registerUser(app, username: "intruder")
            let ownerToken = try await loginUser(app, username: "owner")
            let intruderToken = try await loginUser(app, username: "intruder")

            let eventID = try await createEvent(app, token: ownerToken)

            try await app.testing().test(
                .DELETE, "api/events/\(eventID)",
                beforeRequest: { req in
                    req.headers.bearerAuthorization = .init(token: intruderToken)
                },
                afterResponse: { res async in
                    #expect(res.status == .notFound)
                }
            )
        }
    }
}
