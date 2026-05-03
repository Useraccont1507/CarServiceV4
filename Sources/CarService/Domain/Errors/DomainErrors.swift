//
//  DomainErrors.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

enum DomainErrors: Error {
    // MARK: - User
    case emptyUsername
    case emptyPassword
    case passwordTooShort
    case usernameAlreadyExists
    case invalidCredentials
    case userNotFound
    case usernameTooShort
    // MARK: - ServiceEvent
    case eventNotFound
    case emptyTitle
    case emptyCarName
    case negativeAmount
    case negativeMileage
    case unknownEventType
}
