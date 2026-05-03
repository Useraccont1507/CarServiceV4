//
//  DeleteServiceEventCommandHandler.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct DeleteServiceEventCommandHandler {
    // MARK: - Methods
    static func execute(_ command: DeleteServiceEventCommand, repo: PServiceRepository) async throws {
        guard try await repo.findByID(command.eventID, userID: command.userID) != nil
        else { throw DomainErrors.eventNotFound }
        try await repo.delete(id: command.eventID, userID: command.userID)
    }
}
