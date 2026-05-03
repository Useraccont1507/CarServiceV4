//
//  ServiceEventUpdated.swift
//  CarService
//
//  Created by Illia Verezei on 03.05.2026.
//

import Foundation

struct ServiceEventUpdated: PIntegrationEvent {
    let eventID: UUID
    let userID: UUID
    let occurredAt: Date

    init(eventID: UUID, userID: UUID, occurredAt: Date = Date()) {
        self.eventID = eventID
        self.userID = userID
        self.occurredAt = occurredAt
    }
}
