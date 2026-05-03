//
//  File.swift
//  CarService
//
//  Created by Illia Verezei on 25.04.2026.
//

import Fluent

struct CreateServiceEvent: AsyncMigration {
    // MARK: - Migration
    func prepare(on database: any Database) async throws {
        try await database.schema(ServiceEventEntity.schema)
            .id()
            .field("userID", .uuid, .required, .references(UserEntity.schema, "id", onDelete: .cascade))
            .field("type", .string, .required)
            .field("title", .string, .required)
            .field("amount", .double, .required)
            .field("mileage", .int, .required)
            .field("carName", .string, .required)
            .field("note", .string)
            .field("createdAt", .datetime)
            .create()
    }
    func revert(on database: any Database) async throws {
        try await database.schema(ServiceEventEntity.schema).delete()
    }
}

