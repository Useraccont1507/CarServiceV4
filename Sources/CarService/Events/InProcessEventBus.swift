//
//  InProcessEventBus.swift
//  CarService
//
//  Created by Illia Verezei on 03.05.2026.
//

actor InProcessEventBus: PEventBus {
    // MARK: - Properties
    private typealias AnyHandler = @Sendable (any PIntegrationEvent) async -> Void
    private var handlers: [String: [AnyHandler]] = [:]

    // MARK: - Methods
    func subscribe<E: PIntegrationEvent>(_ type: E.Type, handler: @Sendable @escaping (E) async -> Void) {
        let key = String(describing: type)
        let wrapped: AnyHandler = { event in
            guard let typed = event as? E else { return }
            await handler(typed)
        }
        handlers[key, default: []].append(wrapped)
    }

    // Повертає одразу — обробники виконуються у фонових Task-ах
    func publish(_ event: any PIntegrationEvent) {
        let key = String(describing: Swift.type(of: event))
        guard let eventHandlers = handlers[key] else { return }
        for handler in eventHandlers {
            Task { await handler(event) }
        }
    }
}
