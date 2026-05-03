//
//  GetAllEventsQueryHandler.swift
//  CarService
//
//  Created by Illia Verezei on 03.05.2026.
//

import Foundation

struct GetAllEventsQueryHandler {
    // MARK: - Methods
    static func handle(_ query: GetAllEventsQuery, readRepo: any PServiceEventReadRepository) async throws -> [ServiceEventReadModel] {
        try await readRepo.findAll(forUserID: query.userID)
    }
}
