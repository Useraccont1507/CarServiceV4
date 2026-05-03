//
//  LoginUserCommandHandler.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Vapor
import Foundation

struct LoginUserCommandHandler {
    // MARK: -  Methods
    static func execute(_ command: LoginUserCommand, repo: PUserRepository) async throws -> UUID {
        guard let user = try await repo.findByUsername(command.username)
        else { throw DomainErrors.invalidCredentials }

        let isValid = try Bcrypt.verify(command.password, created: user.passHash)
        guard isValid else { throw DomainErrors.invalidCredentials }

        return user.id
    }
}
