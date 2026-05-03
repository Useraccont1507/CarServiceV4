//
//  CreateServiceEventCommandHandler.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation
import CarServiceAudit

struct CreateServiceEventCommandHandler {
    // MARK: - Methods
    static func execute(
        _ command: CreateServiceEventCommand,
        repo: any PServiceRepository,
        auditService: (any PAuditService)? = nil,
        eventBus: (any PEventBus)? = nil
    ) async throws -> UUID {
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

        // Sync: прямий виклик у тому ж потоці, помилка ігнорується
        if let audit = auditService {
            do {
                try await audit.log(AuditRecord(
                    userID: command.userID,
                    action: .created,
                    entityID: service.id
                ))
            } catch {}
        }

        // Async: публікуємо подію і повертаємось одразу, аудит відбувається у фоні
        if let bus = eventBus {
            await bus.publish(ServiceEventCreated(
                eventID: service.id,
                userID: command.userID,
                type: command.type,
                title: command.title,
                amount: command.amount
            ))
        }

        return service.id
    }
}
