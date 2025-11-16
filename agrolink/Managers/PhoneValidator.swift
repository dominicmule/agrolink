//
//  PhoneValidator.swift
//  agrolink
//
//  Created by AI Assistant on 15/11/2025.
//

import Foundation

struct PhoneValidator {
    /// Validates Kenyan phone number format
    /// Accepts formats: +254XXXXXXXXX, 254XXXXXXXXX, 07XXXXXXXX, 01XXXXXXXX
    static func validate(_ phone: String) -> Bool {
        let cleaned = phone.replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "(", with: "")
            .replacingOccurrences(of: ")", with: "")
        
        // Check for valid Kenyan formats
        let patterns = [
            "^\\+254[0-9]{9}$",      // +254XXXXXXXXX (9 digits after 254)
            "^254[0-9]{9}$",         // 254XXXXXXXXX
            "^0[17][0-9]{8}$"        // 07XXXXXXXX or 01XXXXXXXX
        ]
        
        for pattern in patterns {
            if cleaned.range(of: pattern, options: .regularExpression) != nil {
                return true
            }
        }
        
        return false
    }
    
    /// Normalizes phone number to international format (+254XXXXXXXXX)
    static func normalize(_ phone: String) -> String? {
        let cleaned = phone.replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "(", with: "")
            .replacingOccurrences(of: ")", with: "")
        
        if cleaned.hasPrefix("+254") {
            return cleaned
        } else if cleaned.hasPrefix("254") {
            return "+" + cleaned
        } else if cleaned.hasPrefix("0") {
            return "+254" + String(cleaned.dropFirst())
        }
        
        return nil
    }
    
    /// Formats phone number for display
    static func format(_ phone: String) -> String {
        guard let normalized = normalize(phone) else { return phone }
        
        // Format as +254 XXX XXX XXX
        let digits = String(normalized.dropFirst(4)) // Remove +254
        if digits.count == 9 {
            let part1 = String(digits.prefix(3))
            let part2 = String(digits.dropFirst(3).prefix(3))
            let part3 = String(digits.dropFirst(6))
            return "+254 \(part1) \(part2) \(part3)"
        }
        
        return normalized
    }
}

