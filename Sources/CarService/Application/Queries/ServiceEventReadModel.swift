//
//  ServiceEventReadModel.swift
//  CarService
//
//  Created by Illia Verezei on 03.05.2026.
//

import Foundation

struct ServiceEventReadModel: Equatable {
    // MARK: - Properties
    let id: UUID
    let userID: UUID
    let type: String
    let title: String
    let amount: Double
    let mileage: Int
    let createdAt: Date
    let carName: String
    let note: String?
}
