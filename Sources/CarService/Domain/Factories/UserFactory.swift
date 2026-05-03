//
//  UserFactory.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct UserFactory {
    // MARK: - Methods
    static func create(username: String, passwordHash: String, repository: PUserRepository) async throws -> User {
        let validUsername = try Username(username: username)
        let existing = try await repository.findByUsername(username)
        guard existing == nil else { throw DomainErrors.usernameAlreadyExists }
        return User(id: UUID(), userName: validUsername, passHash: passwordHash)
    }
}
