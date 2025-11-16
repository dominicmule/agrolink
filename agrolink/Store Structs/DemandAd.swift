//
//  DemandAd.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation

struct DemandAd: Identifiable, Codable, Equatable {
    let id: UUID
    let retailerId: UUID
    let produceType: String
    let quantity: Double
    let priceRange: PriceRange
    let preferredLocation: GPSCoordinate?
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case retailerId = "retailer_id"
        case produceType = "produce_type"
        case quantity
        case priceRange = "price_range"
        case preferredLocation = "preferred_location"
        case createdAt = "created_at"
    }
}

struct PriceRange: Codable, Equatable {
    let min: Double
    let max: Double
}
