//
//  RegisterUserCommandHandler.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Vapor
import Foundation

struct RegisterUserCommandHandler {
    // MARK: - Methods
    static func execute(_ command: RegisterUserCommand, repo: PUserRepository) async throws {
        guard command.password.count >= 8 else { throw DomainErrors.passwordTooShort }
        let passwordHash = try Bcrypt.hash(command.password)
        let domain = try await UserFactory.create(
            username: command.username,
            passwordHash: passwordHash,
            repository: repo
        )
        try await repo.save(domain)
    }
}
