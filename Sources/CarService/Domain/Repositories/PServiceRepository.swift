//
//  PServiceRepository.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

protocol PServiceRepository {
    func findAll(forUserID userID: UUID) async throws -> [ServiceEvent]
    func findByID(_ id: UUID, userID: UUID) async throws -> ServiceEvent?
    func save(_ event: ServiceEvent) async throws
    func update(_ event: ServiceEvent) async throws
    func delete(id: UUID, userID: UUID) async throws
}
