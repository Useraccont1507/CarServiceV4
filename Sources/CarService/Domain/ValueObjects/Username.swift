//
//  Username.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct Username: Equatable {
    // MARK: - Properties
    let username: String
    // MARK: - Init
    init(username: String) throws {
        guard username.count >= 3 else { throw DomainErrors.usernameTooShort }
        self.username = username
    }
}
