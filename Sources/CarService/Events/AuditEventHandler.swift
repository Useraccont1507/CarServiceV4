//
//  AuditEventHandler.swift
//  CarService
//
//  Created by Illia Verezei on 03.05.2026.
//

import CarServiceAudit

struct AuditEventHandler {
    // MARK: - Properties
    private let auditService: any PAuditService

    // MARK: - Init
    init(auditService: any PAuditService) {
        self.auditService = auditService
    }

    // MARK: - Methods
    func register(on eventBus: any PEventBus) async {
        let audit = auditService

        await eventBus.subscribe(ServiceEventCreated.self) { event in
            try? await audit.log(AuditRecord(
                userID: event.userID,
                action: .created,
                entityID: event.eventID
            ))
        }

        await eventBus.subscribe(ServiceEventUpdated.self) { event in
            try? await audit.log(AuditRecord(
                userID: event.userID,
                action: .updated,
                entityID: event.eventID
            ))
        }

        await eventBus.subscribe(ServiceEventDeleted.self) { event in
            try? await audit.log(AuditRecord(
                userID: event.userID,
                action: .deleted,
                entityID: event.eventID
            ))
        }
    }
}
