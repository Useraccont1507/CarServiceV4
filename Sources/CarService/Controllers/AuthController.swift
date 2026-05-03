//
//  AuthController.swift
//  CarService
//
//  Created by Illia Verezei on 25.04.2026.
//

import Vapor
import JWT

struct AuthController: RouteCollection {
    // MARK: - Methods
    func boot(routes: any RoutesBuilder) throws {
        let auth = routes.grouped("auth")
        auth.grouped("register").post(use: self.register)
        auth.grouped("login").post(use: self.login)
    }

    @Sendable
    func register(req: Request) async throws -> Response {
        let dto = try req.content.decode(RegisterRequestDTO.self)
        let userRepo = UserRepository(db: req.db)
        let command = RegisterUserCommand(username: dto.username, password: dto.password)
        do {
            try await RegisterUserCommandHandler.execute(command, repo: userRepo)
        } catch let error as DomainErrors {
            throw error.toAbort()
        }
        return Response(status: .created)
    }

    @Sendable
    func login(req: Request) async throws -> LoginResponseDTO {
        let dto = try req.content.decode(LoginRequestDTO.self)
        let userRepo = UserRepository(db: req.db)
        let command = LoginUserCommand(username: dto.username, password: dto.password)
        let userID: UUID
        do {
            userID = try await LoginUserCommandHandler.execute(command, repo: userRepo)
        } catch let error as DomainErrors {
            throw error.toAbort()
        }
        let payload = UserPayload(
            sub: userID,
            exp: .init(value: Date().addingTimeInterval(3600))
        )
        let token = try req.jwt.sign(payload)
        return LoginResponseDTO(accessToken: token)
    }
}
