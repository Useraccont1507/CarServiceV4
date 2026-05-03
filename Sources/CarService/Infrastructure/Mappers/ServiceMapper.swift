//
//  ServiceMapper.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct ServiceEventMapper {
    // MARK: - Methods
    static func toDomain(_ service: ServiceEventEntity) throws -> ServiceEvent {
        return ServiceEvent(
            id: try service.requireID(),
            userId: service.$user.id,
            type: service.type,
            title: service.title,
            amount: try Money(amount: service.amount),
            mileage: try Mileage(mileage: service.mileage),
            createdAt: service.createdAt ?? Date(),
            carName: service.carName,
            note: service.note
        )
    }
    static func toEntity(_ service: ServiceEvent) -> ServiceEventEntity {
        ServiceEventEntity(
            id: service.id,
            userID: service.userId,
            type: service.type,
            title: service.title,
            amount: service.amount.getAmountInDouble(),
            mileage: service.mileage.mileage,
            createdAt: service.createdAt,
            carName: service.carName,
            note: service.note
        )
    }
}
