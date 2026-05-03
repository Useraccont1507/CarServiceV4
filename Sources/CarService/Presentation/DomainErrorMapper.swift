//
//  DomainErrorMapper.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Vapor

extension DomainErrors {
    func toAbort() -> Abort {
        switch self {
        case .emptyUsername:
            return Abort(.badRequest, reason: "Username is empty")
        case .usernameTooShort:
            return Abort(.badRequest, reason: "Username must be at least 3 characters")
        case .usernameAlreadyExists:
            return Abort(.conflict, reason: "User already exists")
        case .emptyPassword:
            return Abort(.badRequest, reason: "Password is empty")
        case .passwordTooShort:
            return Abort(.badRequest, reason: "Password must be at least 8 characters")
        case .invalidCredentials:
            return Abort(.unauthorized, reason: "Invalid username or password")
        case .userNotFound:
            return Abort(.notFound, reason: "User not found")
        case .eventNotFound:
            return Abort(.notFound, reason: "Event not found")
        case .emptyTitle:
            return Abort(.badRequest, reason: "Title is required")
        case .emptyCarName:
            return Abort(.badRequest, reason: "Car name is required")
        case .negativeAmount:
            return Abort(.badRequest, reason: "Amount cannot be negative")
        case .negativeMileage:
            return Abort(.badRequest, reason: "Mileage cannot be negative")
        case .unknownEventType:
            return Abort(.badRequest, reason: "Invalid event type")
        }
    }
}
