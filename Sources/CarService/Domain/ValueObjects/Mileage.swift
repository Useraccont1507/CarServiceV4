//
//  Mileage.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct Mileage: Equatable {
    // MARK: - Properties
    let mileage: Int
    // MARK: - Init
    init(mileage: Int) throws {
        guard mileage >= 0 else { throw DomainErrors.negativeMileage }
        self.mileage = mileage
    }
    // MARK: - Methods
    func getFormattedMileage() -> String {
        String(mileage) + " " + "km"
    }
}
