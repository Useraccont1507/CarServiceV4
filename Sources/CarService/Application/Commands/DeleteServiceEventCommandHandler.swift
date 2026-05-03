//
//  DeleteServiceEventCommandHandler.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation
import CarServiceAudit

struct DeleteServiceEventCommandHandler {
    // MARK: - Methods
    static func execute(
        _ command: DeleteServiceEventCommand,
        repo: any PServiceRepository,
        auditService: (any PAuditService)? = nil,
        eventBus: (any PEventBus)? = nil
    ) async throws {
        guard try await repo.findByID(command.eventID, userID: command.userID) != nil
        else { throw DomainErrors.eventNotFound }

        try await repo.delete(id: command.eventID, userID: command.userID)

        if let audit = auditService {
            do {
                try await audit.log(AuditRecord(
                    userID: command.userID,
                    action: .deleted,
                    entityID: command.eventID
                ))
            } catch {}
        }

        if let bus = eventBus {
            await bus.publish(ServiceEventDeleted(
                eventID: command.eventID,
                userID: command.userID
            ))
        }
    }
}
