//
//  UserEntity.swift
//  CarService
//
//  Created by Illia Verezei on 25.04.2026.
//

import Vapor
import Fluent
import Foundation

final class UserEntity: Model, Content, @unchecked Sendable, Codable {
    // MARK: - Properties
    static let schema = "User"
    @ID(key: .id) var id: UUID?
    @Field(key: "userName") var userName: String
    @Field(key: "passHash") var passHash: String
    // MARK: - Init
    init(id: UUID? = nil, userName: String, passHash: String) {
        self.id = id
        self.userName = userName
        self.passHash = passHash
    }
    init() {}
}


