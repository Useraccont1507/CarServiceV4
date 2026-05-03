//
//  CreateServiceEventCommand.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct CreateServiceEventCommand {
    // MARK: - Properties
    let userID: UUID
    let type: String
    let title: String
    let amount: Double
    let mileage: Int
    let carName: String
    let note: String?
}
