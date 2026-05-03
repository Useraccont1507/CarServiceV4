import NIOSSL
import Fluent
import FluentPostgresDriver
import Leaf
import Vapor
import JWT
import CarServiceAudit

// configures your application
public func configure(_ app: Application) async throws {
    // uncomment to serve files from /Public folder
    // app.middleware.use(FileMiddleware(publicDirectory: app.directory.publicDirectory))

    app.databases.use(DatabaseConfigurationFactory.postgres(configuration: .init(
        hostname: Environment.get("DATABASE_HOST") ?? "localhost",
        port: Environment.get("DATABASE_PORT").flatMap(Int.init(_:)) ?? SQLPostgresConfiguration.ianaPortNumber,
        username: Environment.get("DATABASE_USERNAME") ?? "vapor_username",
        password: Environment.get("DATABASE_PASSWORD") ?? "vapor_password",
        database: Environment.get("DATABASE_NAME") ?? "vapor_database",
        tls: .prefer(try .init(configuration: .clientDefault)))
    ), as: .psql)

    app.migrations.add(CreateUser())
    app.migrations.add(CreateServiceEvent())

    let jwtSecret = Environment.get("JWT_SECRET") ?? "default-secret-change-in-production"
    app.jwt.signers.use(.hs256(key: jwtSecret))

    app.views.use(.leaf)

    // setup event bus and register audit subscriber
    let eventBus = InProcessEventBus()
    await AuditEventHandler(auditService: ConsoleAuditService()).register(on: eventBus)
    app.eventBus = eventBus

    try await app.autoMigrate()

    // register routes
    try routes(app)
}
