//
//  Order.swift
//  agrolink
//
//  Created by Kiro on 16/11/2025.
//

import Foundation

struct Order: Identifiable, Codable, Equatable {
    let id: UUID
    let listingId: UUID
    let retailerId: UUID
    let farmerId: UUID
    let quantity: Double
    let pricePerKg: Double
    let totalAmount: Double
    let deliveryAddress: String?
    let deliveryLocation: GPSCoordinate?
    var status: OrderStatus
    var paymentStatus: PaymentStatus
    var paymentReference: String?
    let createdAt: Date
    var updatedAt: Date
    var deliveredAt: Date?
    var farmerPaidAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case listingId = "listing_id"
        case retailerId = "retailer_id"
        case farmerId = "farmer_id"
        case quantity
        case pricePerKg = "price_per_kg"
        case totalAmount = "total_amount"
        case deliveryAddress = "delivery_address"
        case deliveryLocation = "delivery_location"
        case status
        case paymentStatus = "payment_status"
        case paymentReference = "payment_reference"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case deliveredAt = "delivered_at"
        case farmerPaidAt = "farmer_paid_at"
    }
}

enum OrderStatus: String, Codable {
    case pending = "pending"
    case confirmed = "confirmed"
    case pickedUp = "picked_up"
    case inTransit = "in_transit"
    case delivered = "delivered"
    case cancelled = "cancelled"
}

enum PaymentStatus: String, Codable {
    case pending = "pending"
    case processing = "processing"
    case completed = "completed"
    case failed = "failed"
    case refunded = "refunded"
}
