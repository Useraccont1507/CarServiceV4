//
//  AuditRecord.swift
//  CarServiceAudit
//
//  Created by Illia Verezei on 03.05.2026.
//

import Foundation

public struct AuditRecord: Sendable {
    // MARK: - Properties
    public let userID: UUID
    public let action: AuditAction
    public let entityID: UUID
    public let occurredAt: Date

    // MARK: - Init
    public init(userID: UUID, action: AuditAction, entityID: UUID, occurredAt: Date = Date()) {
        self.userID = userID
        self.action = action
        self.entityID = entityID
        self.occurredAt = occurredAt
    }
}
