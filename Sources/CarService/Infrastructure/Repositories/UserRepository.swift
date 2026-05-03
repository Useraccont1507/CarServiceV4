//
//  UserRepository.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Fluent

struct UserRepository: PUserRepository {
    // MARK: - Properties
    let db: any Database
    // MARK: - Methods
    func findByUsername(_ username: String) async throws -> User? {
        guard let entity = try await UserEntity.query(on: db)
            .filter(\.$userName == username)
            .first() else { return nil }
        return try UserMapper.toDomain(entity)
    }
    func save(_ user: User) async throws {
        try await UserMapper.toEntity(user).save(on: db)
    }
}
