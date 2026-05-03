//
//  UserMapper.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Foundation

struct UserMapper {
    // MARK: - Methods
    static func toDomain(_ user: UserEntity) throws -> User {
        let name = try Username(username: user.userName)
        return User(id: try user.requireID(), userName: name, passHash: user.passHash)
    }
    static func toEntity(_ user: User) -> UserEntity {
        UserEntity(id: user.id, userName: user.userName.username, passHash: user.passHash)
    }
}
