//
//  ServiceEventCreated.swift
//  CarService
//
//  Created by Illia Verezei on 03.05.2026.
//

import Foundation

struct ServiceEventCreated: PIntegrationEvent {
    let eventID: UUID
    let userID: UUID
    let type: String
    let title: String
    let amount: Double
    let occurredAt: Date

    init(eventID: UUID, userID: UUID, type: String, title: String, amount: Double, occurredAt: Date = Date()) {
        self.eventID = eventID
        self.userID = userID
        self.type = type
        self.title = title
        self.amount = amount
        self.occurredAt = occurredAt
    }
}
