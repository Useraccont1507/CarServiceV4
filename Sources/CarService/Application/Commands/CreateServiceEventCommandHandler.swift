//
//  CreateServiceEventCommandHandler.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct CreateServiceEventCommandHandler {
    // MARK: - Properties
    static func execute(_ command: CreateServiceEventCommand, repo: PServiceRepository) async throws -> UUID {
        guard let eventType = EventType(rawValue: command.type)
        else { throw DomainErrors.unknownEventType }

        let service = try ServiceFactory.createServiceEvent(
            userID: command.userID,
            eventType: eventType,
            title: command.title,
            amount: command.amount,
            mileage: command.mileage,
            carName: command.carName,
            note: command.note
        )
        try await repo.save(service)
        return service.id
    }
}
