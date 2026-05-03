//
//  ServiceEvent.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct ServiceEvent: Identifiable, Equatable {
    // MARK: - Properties
    let id: UUID
    let userId: UUID
    let type: EventType
    let title: String
    let amount: Money
    let mileage: Mileage
    let createdAt: Date
    let carName: String
    let note: String?
}
