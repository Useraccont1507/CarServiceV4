//
//  ServiceEventResponseDTO.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Vapor
import Foundation

struct ServiceEventResponseDTO: Content {
    let id: UUID
    let userID: UUID
    let type: String
    let title: String
    let amount: Double
    let mileage: Int
    let createdAt: Date
    let carName: String
    let note: String?

    static func from(_ model: ServiceEventReadModel) -> ServiceEventResponseDTO {
        ServiceEventResponseDTO(
            id: model.id,
            userID: model.userID,
            type: model.type,
            title: model.title,
            amount: model.amount,
            mileage: model.mileage,
            createdAt: model.createdAt,
            carName: model.carName,
            note: model.note
        )
    }
}
