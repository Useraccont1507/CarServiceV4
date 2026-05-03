//
//  GetEventByIDQueryHandler.swift
//  CarService
//
//  Created by Illia Verezei on 03.05.2026.
//

import Foundation

struct GetEventByIDQueryHandler {
    // MARK: - Methods
    static func handle(_ query: GetEventByIDQuery, readRepo: any PServiceEventReadRepository) async throws -> ServiceEventReadModel {
        guard let model = try await readRepo.findByID(query.eventID, userID: query.userID)
        else { throw DomainErrors.eventNotFound }
        return model
    }
}
