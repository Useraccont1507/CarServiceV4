//
//  PUserRepository.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

protocol PUserRepository {
    func findByUsername(_ username: String) async throws -> User?
    func save(_ user: User) async throws
}
