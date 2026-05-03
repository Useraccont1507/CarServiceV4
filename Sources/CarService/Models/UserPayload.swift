//
//  UserPayload.swift
//  CarService
//
//  Created by Illia Verezei on 25.04.2026.
//

import Vapor
import JWT

struct UserPayload: JWTPayload, Authenticatable {
    var sub: UUID
    var exp: ExpirationClaim
    
    func verify(using signer: JWTSigner) throws {
        try exp.verifyNotExpired()
    }
}
