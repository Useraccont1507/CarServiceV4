//
//  EventType.swift
//  CarService
//
//  Created by Illia Verezei on 25.04.2026.
//

import Foundation

enum EventType: String, Codable, CaseIterable {
    case service, repair, fuel, other
}
