//
//  Money.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct Money: Equatable {
    // MARK: - Properties
    let amount: Int
    // MARK: - Init
    init(amount: Double) throws {
        guard amount >= 0 else { throw DomainErrors.negativeAmount }
        self.amount = Int((amount * 100).rounded())
    }
    // MARK: - Methods
    func getAmountFormatted() -> String {
        let decimalAmount = Decimal(amount) / 100
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "UAH"
        formatter.locale = Locale(identifier: "uk_UA")
        return formatter.string(from: decimalAmount as NSDecimalNumber) ?? "\(decimalAmount)"
    }
    func getAmountInDouble() -> Double {
        Double(amount) / 100
    }
}
