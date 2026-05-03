//
//  UpdateEventRequestDTO.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Vapor

struct UpdateEventRequestDTO: Content {
    let title: String?
    let amount: Double?
    let mileage: Int?
    let type: String?
    let carName: String?
    let note: String?
}
