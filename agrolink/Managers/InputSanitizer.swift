//
//  InputSanitizer.swift
//  agrolink
//
//  Created by AI Assistant on 15/11/2025.
//

import Foundation

struct InputSanitizer {
    /// Sanitizes text input by trimming whitespace and limiting length
    static func sanitizeText(_ text: String, maxLength: Int = 1000) -> String {
        return String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxLength))
    }
    
    /// Sanitizes produce type (allows only alphanumeric and spaces)
    static func sanitizeProduceType(_ text: String) -> String {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // Allow letters, numbers, spaces, and common punctuation
        let allowed = CharacterSet.alphanumerics.union(.whitespaces).union(CharacterSet(charactersIn: "-,."))
        return String(String(cleaned.unicodeScalars.filter { allowed.contains($0) }).prefix(100))
    }
    
    /// Sanitizes description text
    static func sanitizeDescription(_ text: String) -> String {
        return sanitizeText(text, maxLength: 2000)
    }
    
    /// Validates and sanitizes quantity
    static func sanitizeQuantity(_ value: String) -> Double? {
        guard let quantity = Double(value.trimmingCharacters(in: .whitespaces)),
              quantity > 0,
              quantity <= 1_000_000 else { // Max 1 million kg
            return nil
        }
        return quantity
    }
    
    /// Validates and sanitizes price
    static func sanitizePrice(_ value: String) -> Double? {
        guard let price = Double(value.trimmingCharacters(in: .whitespaces)),
              price > 0,
              price <= 100_000 else { // Max 100,000 KES per kg
            return nil
        }
        return price
    }
    
    /// Sanitizes notes (for verification)
    static func sanitizeNotes(_ text: String) -> String {
        return sanitizeText(text, maxLength: 500)
    }
}

