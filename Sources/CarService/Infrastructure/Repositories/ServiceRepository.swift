//
//  ServiceRepository.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Fluent
import Foundation

struct ServiceRepository: PServiceRepository {
    // MARK: - Properties
    let db: any Database
    // MARK: - Methods
    func findAll(forUserID userID: UUID) async throws -> [ServiceEvent] {
        let entities = try await ServiceEventEntity.query(on: db)
            .filter(\.$user.$id == userID)
            .all()
        return try entities.map { try ServiceEventMapper.toDomain($0) }
    }
    func findByID(_ id: UUID, userID: UUID) async throws -> ServiceEvent? {
        guard let entity = try await ServiceEventEntity.query(on: db)
            .filter(\.$id == id)
            .filter(\.$user.$id == userID)
            .first()
        else { return nil }
        return try ServiceEventMapper.toDomain(entity)
    }
    func save(_ event: ServiceEvent) async throws {
        let entity = ServiceEventMapper.toEntity(event)
        try await entity.save(on: db)
    }
    func update(_ event: ServiceEvent) async throws {
        guard let entity = try await ServiceEventEntity.find(event.id, on: db)
        else { throw DomainErrors.eventNotFound }
        entity.type = event.type
        entity.title = event.title
        entity.amount = event.amount.getAmountInDouble()
        entity.mileage = event.mileage.mileage
        entity.carName = event.carName
        entity.note = event.note
        try await entity.save(on: db)
    }
    func delete(id: UUID, userID: UUID) async throws {
        guard let entity = try await ServiceEventEntity.query(on: db)
            .filter(\.$id == id)
            .filter(\.$user.$id == userID)
            .first()
        else { throw DomainErrors.eventNotFound }
        try await entity.delete(on: db)
    }
}
