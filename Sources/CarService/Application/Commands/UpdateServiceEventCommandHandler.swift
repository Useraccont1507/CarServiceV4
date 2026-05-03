//
//  UpdateServiceEventCommandHandler.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation
import CarServiceAudit

struct UpdateServiceEventCommandHandler {
    // MARK: - Methods
    static func execute(
        _ command: UpdateServiceEventCommand,
        repo: any PServiceRepository,
        auditService: (any PAuditService)? = nil,
        eventBus: (any PEventBus)? = nil
    ) async throws {
        guard let existing = try await repo.findByID(command.eventID, userID: command.userID)
        else { throw DomainErrors.eventNotFound }

        if let t = command.title, t.trimmingCharacters(in: .whitespaces).isEmpty {
            throw DomainErrors.emptyTitle
        }

        let newAmount = try command.amount.map { try Money(amount: $0) } ?? existing.amount
        let newMileage = try command.mileage.map { try Mileage(mileage: $0) } ?? existing.mileage

        let updated = ServiceEvent(
            id: command.eventID,
            userId: command.userID,
            type: command.type.flatMap { EventType(rawValue: $0) } ?? existing.type,
            title: command.title ?? existing.title,
            amount: newAmount,
            mileage: newMileage,
            createdAt: existing.createdAt,
            carName: command.carName ?? existing.carName,
            note: command.note ?? existing.note
        )
        try await repo.update(updated)

        if let audit = auditService {
            do {
                try await audit.log(AuditRecord(
                    userID: command.userID,
                    action: .updated,
                    entityID: command.eventID
                ))
            } catch {}
        }

        if let bus = eventBus {
            await bus.publish(ServiceEventUpdated(
                eventID: command.eventID,
                userID: command.userID
            ))
        }
    }
}
