//
//  ServiceEventEntity.swift
//  CarService
//
//  Created by Illia Verezei on 25.04.2026.
//

import Vapor
import Fluent
import Foundation


final class ServiceEventEntity: Model, Content, @unchecked Sendable {
    // MARK: - Properties
    static let schema: String = "ServiceEvent"
    @ID(key: .id) var id: UUID?
    @Parent(key: "userID") var user: UserEntity
    @Field(key: "type") var type: EventType
    @Field(key: "title") var title: String
    @Field(key: "amount") var amount: Double
    @Field(key: "mileage") var mileage: Int
    @Timestamp(key: "createdAt", on: .create) var createdAt: Date?
    @Field(key: "carName") var carName: String
    @OptionalField(key: "note") var note: String?
    // MARK: - Init
    init(
        id: UUID? = nil,
        userID: UUID,
        type: EventType,
        title: String,
        amount: Double,
        mileage: Int,
        createdAt: Date? = nil,
        carName: String,
        note: String? = nil
    ) {
        self.id = id
        self.$user.id = userID
        self.type = type
        self.title = title
        self.amount = amount
        self.mileage = mileage
        self.createdAt = createdAt
        self.carName = carName
        self.note = note
    }
    init() {}
}
