//
//  ProduceListing.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation

struct ProduceListing: Identifiable, Codable, Equatable {
    let id: UUID
    let farmerId: UUID
    var produceType: String
    var quantity: Double
    var pricePerKg: Double
    var description: String
    var harvestDate: Date
    var expiryDate: Date
    var readinessDate: Date
    let location: GPSCoordinate
    var photoUrls: [String]
    var status: VerificationStatus
    let createdAt: Date
    var updatedAt: Date
    var verifiedBy: UUID?
    var verifiedAt: Date?
    var rejectionReason: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case farmerId = "farmer_id"
        case produceType = "produce_type"
        case quantity
        case pricePerKg = "price_per_kg"
        case description
        case harvestDate = "harvest_date"
        case expiryDate = "expiry_date"
        case readinessDate = "readiness_date"
        case location
        case photoUrls = "photo_urls"
        case status
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case verifiedBy = "verified_by"
        case verifiedAt = "verified_at"
        case rejectionReason = "rejection_reason"
    }
}

enum VerificationStatus: String, Codable {
    case pending
    case verified
    case rejected
}
