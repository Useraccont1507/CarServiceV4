//
//  CreateUser.swift
//  CarService
//
//  Created by Illia Verezei on 25.04.2026.
//

import Fluent

struct CreateUser: AsyncMigration {
    // MARK: - Methods
    func prepare(on database: any Database) async throws {
        try await database.schema(UserEntity.schema)
            .id()
            .field("userName", .string, .required)
            .field("passHash", .string, .required)
            .create()
    }
    func revert(on database: any Database) async throws {
        try await database.schema(UserEntity.schema).delete()
    }
}
