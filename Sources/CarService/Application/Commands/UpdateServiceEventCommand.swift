//
//  UpdateServiceEventCommand.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct UpdateServiceEventCommand {
    // MARK: - Properties
    let eventID: UUID
    let userID: UUID
    let type: String?
    let title: String?
    let amount: Double?
    let mileage: Int?
    let carName: String?
    let note: String?
}
