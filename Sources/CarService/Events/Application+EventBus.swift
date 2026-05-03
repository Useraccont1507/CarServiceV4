//
//  Application+EventBus.swift
//  CarService
//
//  Created by Illia Verezei on 03.05.2026.
//

import Vapor

extension Application {
    private struct EventBusKey: StorageKey {
        typealias Value = InProcessEventBus
    }

    var eventBus: InProcessEventBus {
        get { storage[EventBusKey.self]! }
        set { storage[EventBusKey.self] = newValue }
    }
}
