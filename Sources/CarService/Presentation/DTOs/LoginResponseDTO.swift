//
//  LoginResponseDTO.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Vapor

struct LoginResponseDTO: Content {
    let accessToken: String
}
