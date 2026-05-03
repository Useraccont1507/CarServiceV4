//
//  ConsoleAuditService.swift
//  CarServiceAudit
//
//  Created by Illia Verezei on 03.05.2026.
//

import Foundation

public struct ConsoleAuditService: PAuditService {
    // MARK: - Init
    public init() {}

    // MARK: - Methods
    public func log(_ record: AuditRecord) async throws {
        let formatter = ISO8601DateFormatter()
        let timestamp = formatter.string(from: record.occurredAt)
        print("[AUDIT] \(timestamp) | action: \(record.action.rawValue) | entityID: \(record.entityID) | userID: \(record.userID)")
    }
}
