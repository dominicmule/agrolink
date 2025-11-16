//
//  Verification.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation

struct Verification: Identifiable, Codable, Equatable {
    let id: UUID
    let listingId: UUID
    let verifierId: UUID
    let status: VerificationStatus
    let notes: String?
    let timestamp: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case listingId = "listing_id"
        case verifierId = "verifier_id"
        case status
        case notes
        case timestamp
    }
}
