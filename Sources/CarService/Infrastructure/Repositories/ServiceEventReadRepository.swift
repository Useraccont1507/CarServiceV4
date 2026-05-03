//
//  ServiceEventReadRepository.swift
//  CarService
//
//  Created by Illia Verezei on 03.05.2026.
//

import Fluent
import Foundation

struct ServiceEventReadRepository: PServiceEventReadRepository {
    // MARK: - Properties
    let db: Database

    // MARK: - Methods
    func findAll(forUserID userID: UUID) async throws -> [ServiceEventReadModel] {
        let entities = try await ServiceEventEntity.query(on: db)
            .filter(\.$user.$id == userID)
            .all()
        return entities.map { toReadModel($0) }
    }

    func findByID(_ id: UUID, userID: UUID) async throws -> ServiceEventReadModel? {
        let entity = try await ServiceEventEntity.query(on: db)
            .filter(\.$id == id)
            .filter(\.$user.$id == userID)
            .first()
        return entity.map { toReadModel($0) }
    }

    // MARK: - Private
    private func toReadModel(_ entity: ServiceEventEntity) -> ServiceEventReadModel {
        ServiceEventReadModel(
            id: entity.id ?? UUID(),
            userID: entity.$user.id,
            type: entity.type.rawValue,
            title: entity.title,
            amount: entity.amount,
            mileage: entity.mileage,
            createdAt: entity.createdAt ?? Date(),
            carName: entity.carName,
            note: entity.note
        )
    }
}
