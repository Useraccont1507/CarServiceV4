//
//  PEventBus.swift
//  CarService
//
//  Created by Illia Verezei on 03.05.2026.
//

protocol PEventBus: Sendable {
    func subscribe<E: PIntegrationEvent>(_ type: E.Type, handler: @Sendable @escaping (E) async -> Void) async
    func publish(_ event: any PIntegrationEvent) async
}
