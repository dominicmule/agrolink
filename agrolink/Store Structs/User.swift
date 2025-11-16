//
//  User.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation

struct User: Identifiable, Codable, Equatable {
    let id: UUID
    var firstName: String
    var lastName: String
    var phone: String
    let role: UserRole
    var farmLocation: GPSCoordinate?
    var mpesaNumber: String?
    let createdAt: Date
    
    // Computed property for full name
    var fullName: String {
        "\(firstName) \(lastName)"
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case firstName = "first_name"
        case lastName = "last_name"
        case phone
        case role
        case farmLocation = "farm_location"
        case mpesaNumber = "mpesa_number"
        case createdAt = "created_at"
    }
}

enum UserRole: String, Codable, CaseIterable {
    case farmer
    case retailer
    case verifier
    
    var displayName: String {
        rawValue.capitalized
    }
}
