//
//  ServiceFactory.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct ServiceFactory {
    // MARK: - Methods
    static func createServiceEvent(
        userID: UUID,
        eventType: EventType,
        title: String,
        amount: Double,
        mileage: Int,
        carName: String,
        note: String?
    ) throws -> ServiceEvent {
        guard title.count > 0 else { throw DomainErrors.emptyTitle }
        let money = try Money(amount: amount)
        let validMileage = try Mileage(mileage: mileage)
        guard carName.count > 0 else { throw DomainErrors.emptyCarName }
        return ServiceEvent(
            id: UUID(),
            userId: userID,
            type: eventType,
            title: title,
            amount: money,
            mileage: validMileage,
            createdAt: Date(),
            carName: carName,
            note: note
        )
    }
}
