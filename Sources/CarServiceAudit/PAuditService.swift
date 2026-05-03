//
//  PAuditService.swift
//  CarServiceAudit
//
//  Created by Illia Verezei on 03.05.2026.
//

public protocol PAuditService: Sendable {
    func log(_ record: AuditRecord) async throws
}
