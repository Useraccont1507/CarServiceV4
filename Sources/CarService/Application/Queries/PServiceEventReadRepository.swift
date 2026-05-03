//
//  PServiceEventReadRepository.swift
//  CarService
//
//  Created by Illia Verezei on 03.05.2026.
//

import Foundation

protocol PServiceEventReadRepository {
    // MARK: - Methods
    func findAll(forUserID userID: UUID) async throws -> [ServiceEventReadModel]
    func findByID(_ id: UUID, userID: UUID) async throws -> ServiceEventReadModel?
}
