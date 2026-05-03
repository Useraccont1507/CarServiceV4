//
//  ServiceEventController.swift
//  CarService
//
//  Created by Illia Verezei on 25.04.2026.
//

import Vapor
import JWT
import Foundation
import CarServiceAudit

struct ServiceEventController: RouteCollection {
    // MARK: - Properties
    private let auditService: any PAuditService
    private let eventBus: any PEventBus

    init(auditService: any PAuditService = ConsoleAuditService(), eventBus: any PEventBus) {
        self.auditService = auditService
        self.eventBus = eventBus
    }

    func boot(routes: RoutesBuilder) throws {
        let events = routes.grouped("api", "events")
            .grouped(UserPayload.authenticator(), UserPayload.guardMiddleware())
        events.get(use: index)
        events.post(use: create)
        events.group(":eventID") { event in
            event.get(use: show)
            event.put(use: update)
            event.delete(use: delete)
        }
    }

    @Sendable
    func index(req: Request) async throws -> [ServiceEventResponseDTO] {
        let payload = try req.auth.require(UserPayload.self)
        let readRepo = ServiceEventReadRepository(db: req.db)
        let query = GetAllEventsQuery(userID: payload.sub)
        do {
            let models = try await GetAllEventsQueryHandler.handle(query, readRepo: readRepo)
            return models.map { ServiceEventResponseDTO.from($0) }
        } catch let error as DomainErrors {
            throw error.toAbort()
        }
    }

    @Sendable
    func create(req: Request) async throws -> Response {
        let payload = try req.auth.require(UserPayload.self)
        let dto = try req.content.decode(CreateEventRequestDTO.self)
        let writeRepo = ServiceRepository(db: req.db)
        let readRepo = ServiceEventReadRepository(db: req.db)
        let command = CreateServiceEventCommand(
            userID: payload.sub,
            type: dto.type,
            title: dto.title,
            amount: dto.amount,
            mileage: dto.mileage,
            carName: dto.carName,
            note: dto.note
        )
        let eventID: UUID
        do {
            eventID = try await CreateServiceEventCommandHandler.execute(command, repo: writeRepo, eventBus: eventBus)
        } catch let error as DomainErrors {
            throw error.toAbort()
        }
        let readQuery = GetEventByIDQuery(eventID: eventID, userID: payload.sub)
        let model = try await GetEventByIDQueryHandler.handle(readQuery, readRepo: readRepo)
        let response = Response(status: .created)
        try response.content.encode(ServiceEventResponseDTO.from(model))
        return response
    }

    @Sendable
    func show(req: Request) async throws -> ServiceEventResponseDTO {
        let payload = try req.auth.require(UserPayload.self)
        guard let eventID = req.parameters.get("eventID", as: UUID.self) else {
            throw Abort(.badRequest, reason: "Invalid event ID")
        }
        let readRepo = ServiceEventReadRepository(db: req.db)
        let query = GetEventByIDQuery(eventID: eventID, userID: payload.sub)
        do {
            let model = try await GetEventByIDQueryHandler.handle(query, readRepo: readRepo)
            return ServiceEventResponseDTO.from(model)
        } catch let error as DomainErrors {
            throw error.toAbort()
        }
    }

    @Sendable
    func update(req: Request) async throws -> ServiceEventResponseDTO {
        let payload = try req.auth.require(UserPayload.self)
        guard let eventID = req.parameters.get("eventID", as: UUID.self) else {
            throw Abort(.badRequest, reason: "Invalid event ID")
        }
        let dto = try req.content.decode(UpdateEventRequestDTO.self)
        let writeRepo = ServiceRepository(db: req.db)
        let readRepo = ServiceEventReadRepository(db: req.db)
        let command = UpdateServiceEventCommand(
            eventID: eventID,
            userID: payload.sub,
            type: dto.type,
            title: dto.title,
            amount: dto.amount,
            mileage: dto.mileage,
            carName: dto.carName,
            note: dto.note
        )
        do {
            try await UpdateServiceEventCommandHandler.execute(command, repo: writeRepo, eventBus: eventBus)
        } catch let error as DomainErrors {
            throw error.toAbort()
        }
        let query = GetEventByIDQuery(eventID: eventID, userID: payload.sub)
        let model = try await GetEventByIDQueryHandler.handle(query, readRepo: readRepo)
        return ServiceEventResponseDTO.from(model)
    }

    @Sendable
    func delete(req: Request) async throws -> HTTPStatus {
        let payload = try req.auth.require(UserPayload.self)
        guard let eventID = req.parameters.get("eventID", as: UUID.self) else {
            throw Abort(.badRequest, reason: "Invalid event ID")
        }
        let writeRepo = ServiceRepository(db: req.db)
        let command = DeleteServiceEventCommand(eventID: eventID, userID: payload.sub)
        do {
            try await DeleteServiceEventCommandHandler.execute(command, repo: writeRepo, eventBus: eventBus)
        } catch let error as DomainErrors {
            throw error.toAbort()
        }
        return .noContent
    }
}
