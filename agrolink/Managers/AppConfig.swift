//
//  AppConfig.swift
//  agrolink
//
//  Created by AI Assistant on 15/11/2025.
//

import Foundation

/// Application configuration for Supabase credentials
/// 
/// IMPORTANT: Use the PUBLIC/ANON key, NOT the service_role key!
/// - Public/Anon key: Safe for client-side apps, restricted by RLS policies
/// - Service Role key: NEVER use in client apps - bypasses all security!
/// 
/// To configure:
/// 1. Create a `SupabaseConfig.plist` file in the app bundle
/// 2. Add keys: `supabaseURL` and `supabaseKey` (use the anon/public key)
/// 3. Or set environment variables: `SUPABASE_URL` and `SUPABASE_KEY`
/// 
/// Find your keys in Supabase Dashboard: Settings > API
/// Use the "anon public" key (starts with eyJ...)
struct AppConfig {
    static let shared = AppConfig()
    
    let supabaseURL: URL
    let supabaseKey: String
    let paystackPublicKey: String
    
    private init() {
        // Try to load from plist first
        if let plistURL = Bundle.main.url(forResource: "SupabaseConfig", withExtension: "plist"),
           let plist = NSDictionary(contentsOf: plistURL),
           let urlString = plist["supabaseURL"] as? String,
           let url = URL(string: urlString),
           let key = plist["supabaseKey"] as? String {
            self.supabaseURL = url
            self.supabaseKey = key
            self.paystackPublicKey = plist["paystackPublicKey"] as? String ?? ""
            return
        }
        
        // Try environment variables
        if let urlString = ProcessInfo.processInfo.environment["SUPABASE_URL"],
           let url = URL(string: urlString),
           let key = ProcessInfo.processInfo.environment["SUPABASE_KEY"] {
            self.supabaseURL = url
            self.supabaseKey = key
            self.paystackPublicKey = ProcessInfo.processInfo.environment["PAYSTACK_PUBLIC_KEY"] ?? ""
            return
        }
        
        // Fallback: Use placeholder (will fail at runtime - developer must configure)
        // This ensures the app compiles but will fail with clear error messages
        print("⚠️ [AppConfig] Supabase credentials not found!")
        print("⚠️ [AppConfig] Please create SupabaseConfig.plist or set SUPABASE_URL and SUPABASE_KEY environment variables")
        
        // Use placeholder that will fail gracefully
        self.supabaseURL = URL(string: "https://your-project.supabase.co")!
        self.supabaseKey = "your-anon-key"
        self.paystackPublicKey = "pk_test_your_paystack_public_key"
    }
}

