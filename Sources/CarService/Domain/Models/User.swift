//
//  User.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct User: Identifiable, Equatable {
    // MARK: - Properties
    let id: UUID
    let userName: Username
    let passHash: String
}
