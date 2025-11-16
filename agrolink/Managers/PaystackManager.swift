//
//  PaystackManager.swift
//  agrolink
//
//  Created by Kiro on 16/11/2025.
//

import Foundation

class PaystackManager {
    static let shared = PaystackManager()
    
    private let publicKey: String
    private let baseURL = "https://api.paystack.co"
    
    init() {
        // Load from config or environment
        self.publicKey = AppConfig.shared.paystackPublicKey
    }
    
    // MARK: - Initialize Transaction
    
    /// Initialize a Paystack transaction
    /// - Parameters:
    ///   - amount: Amount in KES (will be converted to kobo/cents)
    ///   - email: Customer email
    ///   - phone: Customer phone number
    ///   - reference: Unique transaction reference
    /// - Returns: Authorization URL and access code
    func initializeTransaction(
        amount: Double,
        email: String,
        phone: String,
        reference: String
    ) async throws -> (authorizationUrl: String, accessCode: String, reference: String) {
        // Amount should be in kobo (multiply by 100)
        let amountInKobo = Int(amount * 100)
        
        let payload: [String: Any] = [
            "amount": amountInKobo,
            "email": email,
            "currency": "KES",
            "reference": reference,
            "channels": ["mobile_money"], // M-Pesa only
            "metadata": [
                "phone": phone,
                "payment_method": "mpesa"
            ]
        ]
        
        // This will be called via Supabase Edge Function
        // Return placeholder for now - actual implementation in edge function
        throw AgrolinkError.serverError("Use Supabase Edge Function for payment initialization")
    }
    
    // MARK: - Verify Transaction
    
    /// Verify a Paystack transaction
    /// - Parameter reference: Transaction reference
    /// - Returns: Transaction verification result
    func verifyTransaction(reference: String) async throws -> PaymentVerification {
        // This will be called via Supabase Edge Function
        throw AgrolinkError.serverError("Use Supabase Edge Function for payment verification")
    }
}

// MARK: - Payment Models

struct PaymentVerification: Codable {
    let status: Bool
    let message: String
    let data: PaymentData?
}

struct PaymentData: Codable {
    let reference: String
    let amount: Int
    let currency: String
    let status: String
    let paidAt: String?
    let channel: String
    
    enum CodingKeys: String, CodingKey {
        case reference
        case amount
        case currency
        case status
        case paidAt = "paid_at"
        case channel
    }
}
