//
//  RegisterRequestDTO.swift
//  CarService
//
//  Created by Illia Verezei on 26.04.2026.
//

import Vapor

struct RegisterRequestDTO: Content {
    let username: String
    let password: String
}
