//
//  SupabaseManager.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation
import Supabase

class SupabaseManager {
    static let shared = SupabaseManager()
    let client: SupabaseClient
    
    private let flexibleDateDecoder: JSONDecoder
    private let networkMonitor = NetworkMonitor.shared
    private let supabaseURL: URL
    private let supabaseKey: String
    
    init() {
        let config = AppConfig.shared
        self.supabaseURL = config.supabaseURL
        self.supabaseKey = config.supabaseKey
        client = SupabaseClient(
            supabaseURL: config.supabaseURL,
            supabaseKey: config.supabaseKey
        )
        
        flexibleDateDecoder = JSONDecoder()
        flexibleDateDecoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let dateString = try container.decode(String.self)
            
            // Try ISO8601 with fractional seconds (e.g., "2024-11-16T10:30:45.123Z")
            let isoFormatter = ISO8601DateFormatter()
            isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = isoFormatter.date(from: dateString) {
                return date
            }
            
            // Try ISO8601 without fractional seconds (e.g., "2024-11-16T10:30:45Z")
            isoFormatter.formatOptions = [.withInternetDateTime]
            if let date = isoFormatter.date(from: dateString) {
                return date
            }
            
            // Try date-only format (e.g., "2024-11-16") - common for DATE fields
            let dateOnlyFormatter = DateFormatter()
            dateOnlyFormatter.dateFormat = "yyyy-MM-dd"
            dateOnlyFormatter.timeZone = TimeZone(secondsFromGMT: 0)
            if let date = dateOnlyFormatter.date(from: dateString) {
                return date
            }
            
            // Try timestamp format (e.g., "2024-11-16 10:30:45")
            let fallbackFormatter = DateFormatter()
            fallbackFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
            fallbackFormatter.timeZone = TimeZone(secondsFromGMT: 0)
            if let date = fallbackFormatter.date(from: dateString) {
                return date
            }
            
            // Try timestamp with timezone (e.g., "2024-11-16 10:30:45+00")
            fallbackFormatter.dateFormat = "yyyy-MM-dd HH:mm:ssZ"
            if let date = fallbackFormatter.date(from: dateString) {
                return date
            }
            
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Cannot decode date from string: '\(dateString)'. Tried ISO8601, date-only (yyyy-MM-dd), and timestamp formats."
            )
        }
    }
    
    // MARK: - Network & Retry Helpers
    
    /// Executes an async operation with network check and retry logic
    /// - Parameters:
    ///   - maxAttempts: Maximum number of retry attempts (default: 3)
    ///   - operation: The async operation to execute
    /// - Returns: The result of the operation
    private func executeWithRetry<T>(
        maxAttempts: Int = 3,
        operation: @escaping () async throws -> T
    ) async throws -> T {
        // Check network availability first
        try networkMonitor.checkNetworkAvailability()
        
        var lastError: Error?
        
        for attempt in 1...maxAttempts {
            do {
                return try await operation()
            } catch {
                lastError = error
                
                // If this was the last attempt, throw the error
                if attempt == maxAttempts {
                    print("❌ [SupabaseManager] Operation failed after \(maxAttempts) attempts: \(error.localizedDescription)")
                    throw error
                }
                
                // Calculate exponential backoff delay: 2^attempt seconds
                let delaySeconds = pow(2.0, Double(attempt))
                print("⚠️ [SupabaseManager] Attempt \(attempt) failed, retrying in \(delaySeconds)s...")
                
                // Wait before retrying
                try await Task.sleep(nanoseconds: UInt64(delaySeconds * 1_000_000_000))
            }
        }
        
        // This should never be reached, but satisfy the compiler
        throw lastError ?? AgrolinkError.serverError("Unknown error occurred")
    }
    
    // MARK: - Authentication
    
    /// Get current session if user is already authenticated
    func getCurrentSession() async throws -> User? {
        do {
            // Get current session - throws if no session exists
            let session = try await client.auth.session
            
            // Fetch user details from users table
            let response = try await self.client
                .from("users")
                .select()
                .eq("id", value: session.user.id.uuidString)
                .single()
                .execute()
            
            return try self.flexibleDateDecoder.decode(User.self, from: response.data)
        } catch {
            // No session or error - return nil
            // This is expected when user is not logged in
            return nil
        }
    }
    
    /// Sign up a new user with phone number and password
    /// - Parameters:
    ///   - phone: Phone number (will be normalized to +254XXXXXXXXX format)
    ///   - password: User password
    ///   - firstName: User's first name
    ///   - lastName: User's last name
    ///   - role: User role (farmer, retailer, verifier)
    /// - Returns: Created User object
    func signUp(phone: String, password: String, firstName: String, lastName: String, role: UserRole) async throws -> User {
        return try await executeWithRetry {
            // Normalize phone number to +254XXXXXXXXX format
            guard let normalizedPhone = PhoneValidator.normalize(phone) else {
                throw AgrolinkError.authenticationFailed
            }
            
            // Sign up using phone authentication with password
            // Convert metadata to AnyJSON format required by Supabase SDK
            let metadata: [String: AnyJSON] = [
                "phone": .string(normalizedPhone),
                "first_name": .string(firstName),
                "last_name": .string(lastName),
                "role": .string(role.rawValue)
            ]
            
            let authResponse = try await self.client.auth.signUp(
                phone: normalizedPhone,
                password: password,
                data: metadata
            )
            
            let userId = authResponse.user.id
            
            // Check if phone confirmation is required
            if authResponse.user.phoneConfirmedAt == nil {
                print("⚠️ [SupabaseManager] Phone confirmation required - user needs to verify OTP")
                // For phone confirmation flow, we might need to handle OTP verification
                // For now, we'll continue and try to fetch the user profile
            }
            
            // Wait longer for auth state to propagate in phone auth
            try await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
            
            // Try to refresh session multiple times
            var sessionEstablished = false
            for attempt in 1...3 {
                do {
                    _ = try await self.client.auth.session
                    print("✅ [SupabaseManager] Session confirmed after signup (attempt \(attempt))")
                    sessionEstablished = true
                    break
                } catch {
                    print("⚠️ [SupabaseManager] Session attempt \(attempt) failed: \(error.localizedDescription)")
                    if attempt < 3 {
                        try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
                    }
                }
            }
            
            if !sessionEstablished {
                print("⚠️ [SupabaseManager] Session not established, but continuing...")
            }
            
            // Wait for the trigger to create the user profile, with retries
            // Phone auth might need more time for profile creation
            var user: User?
            var attempts = 0
            let maxAttempts = 15 // Increased for phone auth
            
            while user == nil && attempts < maxAttempts {
                attempts += 1
                
                // Progressive delay: start with 0.5s, increase to 1s after attempt 5
                let delayNanoseconds = attempts <= 5 ? 500_000_000 : 1_000_000_000
                try await Task.sleep(nanoseconds: UInt64(delayNanoseconds))
                
                // Try to fetch user profile with multiple strategies
                do {
                    // Strategy 1: Try with user ID
                    let response = try await self.client
                        .from("users")
                        .select()
                        .eq("id", value: userId.uuidString)
                        .execute()
                    
                    let users = try self.flexibleDateDecoder.decode([User].self, from: response.data)
                    
                    if let fetchedUser = users.first {
                        user = fetchedUser
                        print("✅ [SupabaseManager] User profile found on attempt \(attempts)")
                        break
                    } else {
                        print("⚠️ [SupabaseManager] Attempt \(attempts): Query succeeded but returned 0 rows")
                        
                        // Strategy 2: Try with phone number (for phone auth)
                        if attempts > 5 {
                            do {
                                let phoneResponse = try await self.client
                                    .from("users")
                                    .select()
                                    .eq("phone", value: normalizedPhone)
                                    .execute()
                                
                                let phoneUsers = try self.flexibleDateDecoder.decode([User].self, from: phoneResponse.data)
                                
                                if let phoneUser = phoneUsers.first {
                                    user = phoneUser
                                    print("✅ [SupabaseManager] User profile found by phone on attempt \(attempts)")
                                    break
                                }
                            } catch {
                                print("⚠️ [SupabaseManager] Phone lookup failed: \(error.localizedDescription)")
                            }
                        }
                        
                        continue
                    }
                } catch let fetchError {
                    print("⚠️ [SupabaseManager] Attempt \(attempts) failed to fetch user: \(fetchError.localizedDescription)")
                    
                    // If we're past halfway and getting consistent errors, try manual creation
                    if attempts > maxAttempts / 2 {
                        print("⚠️ [SupabaseManager] Attempting manual user creation on attempt \(attempts)...")
                        
                        do {
                            let newUser = User(
                                id: userId,
                                firstName: firstName,
                                lastName: lastName,
                                phone: normalizedPhone,
                                role: role,
                                farmLocation: nil,
                                mpesaNumber: nil,
                                createdAt: Date()
                            )
                            
                            // Try upsert - this should work even with RLS
                            let response = try await self.client
                                .from("users")
                                .upsert(newUser, onConflict: "id", ignoreDuplicates: false)
                                .select()
                                .execute()
                            
                            let upsertUsers = try self.flexibleDateDecoder.decode([User].self, from: response.data)
                            
                            if let upsertedUser = upsertUsers.first {
                                user = upsertedUser
                                print("✅ [SupabaseManager] User profile created via upsert on attempt \(attempts)")
                                break
                            }
                        } catch let upsertError {
                            print("⚠️ [SupabaseManager] Manual upsert failed on attempt \(attempts): \(upsertError.localizedDescription)")
                        }
                    }
                    
                    if attempts >= maxAttempts {
                        print("❌ [SupabaseManager] All attempts failed. Last error: \(fetchError.localizedDescription)")
                        throw AgrolinkError.serverError("Failed to create or fetch user profile after \(maxAttempts) attempts. Error: \(fetchError.localizedDescription)")
                    }
                }
            }
            
            guard let finalUser = user else {
                throw AgrolinkError.serverError("Failed to create user profile")
            }
            
            return finalUser
        }
    }
    
    func signIn(phone: String, password: String) async throws -> User {
        return try await executeWithRetry {
            // Normalize phone number to +254XXXXXXXXX format
            guard let normalizedPhone = PhoneValidator.normalize(phone) else {
                throw AgrolinkError.authenticationFailed
            }
            
            // Sign in using phone authentication with password
            let authResponse = try await self.client.auth.signIn(
                phone: normalizedPhone,
                password: password
            )
            let userId = authResponse.user.id
            
            // Fetch user details from users table
            let response = try await self.client
                .from("users")
                .select()
                .eq("id", value: userId.uuidString)
                .single()
                .execute()
            
            return try self.flexibleDateDecoder.decode(User.self, from: response.data)
        }
    }
    
    func signOut() async throws {
        try await executeWithRetry {
            try await self.client.auth.signOut()
        }
    }
    
    func resetPassword(phone: String) async throws {
        try await executeWithRetry {
            // Normalize phone number to +254XXXXXXXXX format
            guard let normalizedPhone = PhoneValidator.normalize(phone) else {
                throw AgrolinkError.authenticationFailed
            }
            // Reset password via phone using OTP flow
            // Note: Supabase phone auth password reset requires OTP
            // Send OTP to phone number for password reset
            try await self.client.auth.signInWithOTP(phone: normalizedPhone, shouldCreateUser: false)
        }
    }
    
    /// Verify phone number with OTP (if phone confirmations are enabled)
    /// - Parameters:
    ///   - phone: Phone number
    ///   - otp: OTP code received via SMS
    /// - Returns: User object after verification
    func verifyPhone(phone: String, otp: String) async throws -> User {
        return try await executeWithRetry {
            // Normalize phone number
            guard let normalizedPhone = PhoneValidator.normalize(phone) else {
                throw AgrolinkError.authenticationFailed
            }
            
            // Verify the OTP
            let authResponse = try await self.client.auth.verifyOTP(
                phone: normalizedPhone,
                token: otp,
                type: .sms
            )
            
            let userId = authResponse.user.id
            
            // Wait for session to be established
            try await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
            
            // Fetch user profile
            let response = try await self.client
                .from("users")
                .select()
                .eq("id", value: userId.uuidString)
                .execute()
            
            let users = try self.flexibleDateDecoder.decode([User].self, from: response.data)
            
            guard let user = users.first else {
                throw AgrolinkError.serverError("User profile not found after phone verification")
            }
            
            return user
        }
    }
    
    /// Resend OTP for phone verification
    /// - Parameter phone: Phone number to send OTP to
    func resendOTP(phone: String) async throws {
        try await executeWithRetry {
            guard let normalizedPhone = PhoneValidator.normalize(phone) else {
                throw AgrolinkError.authenticationFailed
            }
            
            try await self.client.auth.signInWithOTP(
                phone: normalizedPhone,
                shouldCreateUser: false
            )
        }
    }
    
    // MARK: - User Operations
    
    func fetchUser(id: UUID) async throws -> User {
        print("🔍 [SupabaseManager] Fetching user: \(id)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            let response = try await self.client
                .from("users")
                .select()
                .eq("id", value: id.uuidString)
                .execute()
            
            // Debug: Print raw response
            if let jsonString = String(data: response.data, encoding: .utf8) {
                print("📦 [SupabaseManager] Fetch user raw response: \(jsonString)")
            }
            
            let users = try self.flexibleDateDecoder.decode([User].self, from: response.data)
            
            guard let user = users.first else {
                throw AgrolinkError.serverError("User not found with id: \(id)")
            }
            
            print("✅ [SupabaseManager] User fetched successfully: \(user.fullName)")
            return user
            
        } catch let decodingError as DecodingError {
            print("❌ [SupabaseManager] Decoding error in fetchUser: \(decodingError)")
            throw AgrolinkError.serverError("Failed to decode user: \(decodingError.localizedDescription)")
        } catch {
            print("❌ [SupabaseManager] Fetch user error: \(error)")
            throw error
        }
    }
    
    func updateUser(_ user: User) async throws -> User {
        print("🔍 [SupabaseManager] Updating user: \(user.id)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            let response = try await self.client
                .from("users")
                .update(user)
                .eq("id", value: user.id.uuidString)
                .select()
                .execute()
            
            let users = try self.flexibleDateDecoder.decode([User].self, from: response.data)
            
            guard let updatedUser = users.first else {
                throw AgrolinkError.serverError("No user returned from update")
            }
            
            print("✅ [SupabaseManager] User updated successfully")
            return updatedUser
            
        } catch {
            print("❌ [SupabaseManager] Update user error: \(error)")
            throw error
        }
    }
    
    // MARK: - Listing Operations
    
    func fetchListings(filters: ListingFilters? = nil) async throws -> [ProduceListing] {
        print("🔍 [SupabaseManager] Fetching listings with filters: \(String(describing: filters))")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            var query = self.client
                .from("listings")
                .select()
            
            // Apply filters if provided
            if let filters = filters {
                if let produceType = filters.produceType {
                    query = query.eq("produce_type", value: produceType)
                }
                if let maxPrice = filters.maxPrice {
                    query = query.lte("price_per_kg", value: maxPrice)
                }
                if filters.verifiedOnly {
                    query = query.eq("status", value: "verified")
                }
            }
            
            let response = try await query
                .order("created_at", ascending: false)
                .execute()
            
            // Debug: Print raw response
            if let jsonString = String(data: response.data, encoding: .utf8) {
                print("📦 [SupabaseManager] Fetch listings raw response: \(jsonString.prefix(500))...")
            }
            
            let listings = try self.flexibleDateDecoder.decode([ProduceListing].self, from: response.data)
            print("✅ [SupabaseManager] Fetched \(listings.count) listings")
            return listings
            
        } catch let decodingError as DecodingError {
            print("❌ [SupabaseManager] Decoding error in fetchListings: \(decodingError)")
            
            // Print detailed decoding error
            switch decodingError {
            case .keyNotFound(let key, let context):
                print("   Key '\(key.stringValue)' not found: \(context.debugDescription)")
            case .typeMismatch(let type, let context):
                print("   Type mismatch for type \(type): \(context.debugDescription)")
            case .valueNotFound(let type, let context):
                print("   Value not found for type \(type): \(context.debugDescription)")
            case .dataCorrupted(let context):
                print("   Data corrupted: \(context.debugDescription)")
            @unknown default:
                print("   Unknown decoding error")
            }
            
            throw AgrolinkError.serverError("Failed to decode listings: \(decodingError.localizedDescription)")
        } catch {
            print("❌ [SupabaseManager] Fetch listings error: \(error)")
            throw error
        }
    }
    
    func fetchListings(farmerId: UUID) async throws -> [ProduceListing] {
        print("🔍 [SupabaseManager] Fetching listings for farmer: \(farmerId)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            let response = try await self.client
                .from("listings")
                .select()
                .eq("farmer_id", value: farmerId.uuidString)
                .order("created_at", ascending: false)
                .execute()
            
            // Debug: Print raw response
            if let jsonString = String(data: response.data, encoding: .utf8) {
                print("📦 [SupabaseManager] Fetch farmer listings raw response: \(jsonString.prefix(500))...")
            }
            
            let listings = try self.flexibleDateDecoder.decode([ProduceListing].self, from: response.data)
            print("✅ [SupabaseManager] Fetched \(listings.count) listings for farmer")
            return listings
            
        } catch let decodingError as DecodingError {
            print("❌ [SupabaseManager] Decoding error in fetchListings(farmerId): \(decodingError)")
            
            // Print detailed decoding error
            switch decodingError {
            case .keyNotFound(let key, let context):
                print("   Key '\(key.stringValue)' not found: \(context.debugDescription)")
            case .typeMismatch(let type, let context):
                print("   Type mismatch for type \(type): \(context.debugDescription)")
            case .valueNotFound(let type, let context):
                print("   Value not found for type \(type): \(context.debugDescription)")
            case .dataCorrupted(let context):
                print("   Data corrupted: \(context.debugDescription)")
            @unknown default:
                print("   Unknown decoding error")
            }
            
            throw AgrolinkError.serverError("Failed to decode farmer listings: \(decodingError.localizedDescription)")
        } catch {
            print("❌ [SupabaseManager] Fetch farmer listings error: \(error)")
            throw error
        }
    }
    
    func fetchListing(id: UUID) async throws -> ProduceListing {
        print("🔍 [SupabaseManager] Fetching listing: \(id)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            let response = try await self.client
                .from("listings")
                .select()
                .eq("id", value: id.uuidString)
                .execute()
            
            let listings = try self.flexibleDateDecoder.decode([ProduceListing].self, from: response.data)
            
            guard let listing = listings.first else {
                throw AgrolinkError.serverError("Listing not found with id: \(id)")
            }
            
            print("✅ [SupabaseManager] Listing fetched successfully")
            return listing
            
        } catch {
            print("❌ [SupabaseManager] Fetch listing error: \(error)")
            throw error
        }
    }
    
    func createListing(_ listing: ProduceListing) async throws -> ProduceListing {
        // Don't use retry logic for insert operations - they have side effects
        // and may succeed on first attempt but fail on retry with duplicate key errors
        try networkMonitor.checkNetworkAvailability()
        
        do {
            let response = try await self.client
                .from("listings")
                .insert(listing)
                .select()
                .execute()
            
            // Debug: Print raw response
            if let jsonString = String(data: response.data, encoding: .utf8) {
                print("📦 [SupabaseManager] Raw response: \(jsonString)")
            }
            
            // Decode as array first (Supabase returns arrays even for single inserts)
            let listings = try self.flexibleDateDecoder.decode([ProduceListing].self, from: response.data)
            
            guard let createdListing = listings.first else {
                throw AgrolinkError.serverError("No listing returned from insert")
            }
            
            print("✅ [SupabaseManager] Listing created successfully: \(createdListing.id)")
            return createdListing
            
        } catch let decodingError as DecodingError {
            print("❌ [SupabaseManager] Decoding error: \(decodingError)")
            throw AgrolinkError.serverError("Failed to decode listing response: \(decodingError.localizedDescription)")
        } catch {
            print("❌ [SupabaseManager] Create listing error: \(error)")
            throw error
        }
    }
    
    func updateListing(_ listing: ProduceListing) async throws -> ProduceListing {
        print("🔍 [SupabaseManager] Updating listing: \(listing.id)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            let response = try await self.client
                .from("listings")
                .update(listing)
                .eq("id", value: listing.id.uuidString)
                .select()
                .execute()
            
            let listings = try self.flexibleDateDecoder.decode([ProduceListing].self, from: response.data)
            
            guard let updatedListing = listings.first else {
                throw AgrolinkError.serverError("No listing returned from update")
            }
            
            print("✅ [SupabaseManager] Listing updated successfully")
            return updatedListing
            
        } catch {
            print("❌ [SupabaseManager] Update listing error: \(error)")
            throw error
        }
    }
    
    func deleteListing(id: UUID) async throws {
        print("🔍 [SupabaseManager] Deleting listing: \(id)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            try await self.client
                .from("listings")
                .delete()
                .eq("id", value: id.uuidString)
                .execute()
            
            print("✅ [SupabaseManager] Listing deleted successfully")
            
        } catch {
            print("❌ [SupabaseManager] Delete listing error: \(error)")
            throw error
        }
    }
    
    // MARK: - Verification Operations
    
    func createVerification(_ verification: Verification) async throws -> Verification {
        // Don't use retry logic for insert operations - they have side effects
        // and may succeed on first attempt but fail on retry with duplicate key errors
        try networkMonitor.checkNetworkAvailability()
        
        let response = try await self.client
            .from("verifications")
            .insert(verification)
            .select()
            .execute()
        
        // Decode as array first (Supabase returns arrays even for single inserts)
        let verifications = try self.flexibleDateDecoder.decode([Verification].self, from: response.data)
        
        guard let createdVerification = verifications.first else {
            throw AgrolinkError.serverError("No verification returned from insert")
        }
        
        return createdVerification
    }
    
    func fetchVerifications(listingId: UUID) async throws -> [Verification] {
        print("🔍 [SupabaseManager] Fetching verifications for listing: \(listingId)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            let response = try await self.client
                .from("verifications")
                .select()
                .eq("listing_id", value: listingId.uuidString)
                .order("timestamp", ascending: false)
                .execute()
            
            let verifications = try self.flexibleDateDecoder.decode([Verification].self, from: response.data)
            print("✅ [SupabaseManager] Fetched \(verifications.count) verifications")
            return verifications
            
        } catch {
            print("❌ [SupabaseManager] Fetch verifications error: \(error)")
            throw error
        }
    }
    
    // MARK: - Storage Operations
    
    /// Upload progress callback
    typealias UploadProgressHandler = (Double) -> Void
    
    /// Uploads a photo with retry logic and exponential backoff
    /// - Parameters:
    ///   - data: Image data to upload
    ///   - listingId: ID of the listing this photo belongs to
    ///   - progressHandler: Optional callback for upload progress (0.0 to 1.0)
    /// - Returns: Public URL of the uploaded photo
    func uploadPhoto(data: Data, listingId: UUID, progressHandler: UploadProgressHandler? = nil) async throws -> String {
        // Check network availability first
        try networkMonitor.checkNetworkAvailability()
        
        let fileName = "\(listingId.uuidString)/\(UUID().uuidString).jpg"
        let maxAttempts = 3
        var lastError: Error?
        
        for attempt in 1...maxAttempts {
            do {
                // Report progress at start of attempt
                progressHandler?(Double(attempt - 1) / Double(maxAttempts))
                
                try await client.storage
                    .from("produce-photos")
                    .upload(
                        path: fileName,
                        file: data,
                        options: FileOptions(
                            cacheControl: "3600",
                            upsert: false
                        )
                    )
                
                // Get public URL
                let url = try client.storage
                    .from("produce-photos")
                    .getPublicURL(path: fileName)
                
                // Report completion
                progressHandler?(1.0)
                
                return url.absoluteString
                
            } catch {
                lastError = error
                
                // If this was the last attempt, throw the error
                if attempt == maxAttempts {
                    throw AgrolinkError.uploadFailed
                }
                
                // Calculate exponential backoff delay: 2^attempt seconds
                let delaySeconds = pow(2.0, Double(attempt))
                print("⚠️ [SupabaseManager] Upload attempt \(attempt) failed, retrying in \(delaySeconds)s...")
                
                // Wait before retrying
                try await Task.sleep(nanoseconds: UInt64(delaySeconds * 1_000_000_000))
            }
        }
        
        // This should never be reached, but satisfy the compiler
        throw lastError ?? AgrolinkError.uploadFailed
    }
    
    func deletePhoto(url: String) async throws {
        print("🔍 [SupabaseManager] Deleting photo: \(url)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            // Extract path from URL
            guard let urlComponents = URLComponents(string: url),
                  let path = urlComponents.path.split(separator: "/").last else {
                throw AgrolinkError.invalidInput("Invalid photo URL")
            }
            
            try await self.client.storage
                .from("produce-photos")
                .remove(paths: [String(path)])
            
            print("✅ [SupabaseManager] Photo deleted successfully")
            
        } catch {
            print("❌ [SupabaseManager] Delete photo error: \(error)")
            throw error
        }
    }
    
    // MARK: - Demand Ad Operations
    
    func fetchDemandAds() async throws -> [DemandAd] {
        print("🔍 [SupabaseManager] Fetching demand ads")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            let response = try await self.client
                .from("demand_ads")
                .select()
                .order("created_at", ascending: false)
                .execute()
            
            let demandAds = try self.flexibleDateDecoder.decode([DemandAd].self, from: response.data)
            print("✅ [SupabaseManager] Fetched \(demandAds.count) demand ads")
            return demandAds
            
        } catch {
            print("❌ [SupabaseManager] Fetch demand ads error: \(error)")
            throw error
        }
    }
    
    func createDemandAd(_ ad: DemandAd) async throws -> DemandAd {
        // Don't use retry logic for insert operations - they have side effects
        // and may succeed on first attempt but fail on retry with duplicate key errors
        try networkMonitor.checkNetworkAvailability()
        
        let response = try await self.client
            .from("demand_ads")
            .insert(ad)
            .select()
            .execute()
        
        // Decode as array first (Supabase returns arrays even for single inserts)
        let ads = try self.flexibleDateDecoder.decode([DemandAd].self, from: response.data)
        
        guard let createdAd = ads.first else {
            throw AgrolinkError.serverError("No demand ad returned from insert")
        }
        
        return createdAd
    }
    
    func deleteDemandAd(id: UUID) async throws {
        print("🔍 [SupabaseManager] Deleting demand ad: \(id)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            try await self.client
                .from("demand_ads")
                .delete()
                .eq("id", value: id.uuidString)
                .execute()
            
            print("✅ [SupabaseManager] Demand ad deleted successfully")
            
        } catch {
            print("❌ [SupabaseManager] Delete demand ad error: \(error)")
            throw error
        }
    }
    
    // MARK: - Order Operations
    
    func createOrder(_ order: Order) async throws -> Order {
        // Don't use retry logic for insert operations
        try networkMonitor.checkNetworkAvailability()
        
        let response = try await self.client
            .from("orders")
            .insert(order)
            .select()
            .execute()
        
        let orders = try self.flexibleDateDecoder.decode([Order].self, from: response.data)
        
        guard let createdOrder = orders.first else {
            throw AgrolinkError.serverError("No order returned from insert")
        }
        
        print("✅ [SupabaseManager] Order created successfully: \(createdOrder.id)")
        return createdOrder
    }
    
    func fetchOrder(id: UUID) async throws -> Order {
        print("🔍 [SupabaseManager] Fetching order: \(id)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            let response = try await self.client
                .from("orders")
                .select()
                .eq("id", value: id.uuidString)
                .execute()
            
            let orders = try self.flexibleDateDecoder.decode([Order].self, from: response.data)
            
            guard let order = orders.first else {
                throw AgrolinkError.serverError("Order not found with id: \(id)")
            }
            
            print("✅ [SupabaseManager] Order fetched successfully")
            return order
            
        } catch {
            print("❌ [SupabaseManager] Fetch order error: \(error)")
            throw error
        }
    }
    
    func fetchOrders(retailerId: UUID) async throws -> [Order] {
        print("🔍 [SupabaseManager] Fetching orders for retailer: \(retailerId)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            let response = try await self.client
                .from("orders")
                .select()
                .eq("retailer_id", value: retailerId.uuidString)
                .order("created_at", ascending: false)
                .execute()
            
            let orders = try self.flexibleDateDecoder.decode([Order].self, from: response.data)
            print("✅ [SupabaseManager] Fetched \(orders.count) orders for retailer")
            return orders
            
        } catch {
            print("❌ [SupabaseManager] Fetch retailer orders error: \(error)")
            throw error
        }
    }
    
    func fetchOrders(farmerId: UUID) async throws -> [Order] {
        print("🔍 [SupabaseManager] Fetching orders for farmer: \(farmerId)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            let response = try await self.client
                .from("orders")
                .select()
                .eq("farmer_id", value: farmerId.uuidString)
                .order("created_at", ascending: false)
                .execute()
            
            let orders = try self.flexibleDateDecoder.decode([Order].self, from: response.data)
            print("✅ [SupabaseManager] Fetched \(orders.count) orders for farmer")
            return orders
            
        } catch {
            print("❌ [SupabaseManager] Fetch farmer orders error: \(error)")
            throw error
        }
    }
    
    func updateOrder(_ order: Order) async throws -> Order {
        print("🔍 [SupabaseManager] Updating order: \(order.id)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            let response = try await self.client
                .from("orders")
                .update(order)
                .eq("id", value: order.id.uuidString)
                .select()
                .execute()
            
            let orders = try self.flexibleDateDecoder.decode([Order].self, from: response.data)
            
            guard let updatedOrder = orders.first else {
                throw AgrolinkError.serverError("No order returned from update")
            }
            
            print("✅ [SupabaseManager] Order updated successfully")
            return updatedOrder
            
        } catch {
            print("❌ [SupabaseManager] Update order error: \(error)")
            throw error
        }
    }
    
    // MARK: - Payment Operations (via Edge Functions)
    
    /// Initialize payment via Supabase Edge Function
    func initializePayment(orderId: UUID, amount: Double, phone: String) async throws -> PaymentInitResponse {
        print("🔍 [SupabaseManager] Initializing payment for order: \(orderId)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            // Build the function URL
            guard let functionURL = URL(string: "\(supabaseURL.absoluteString)/functions/v1/initialize-payment") else {
                throw AgrolinkError.serverError("Invalid function URL")
            }
            
            print("🔗 [SupabaseManager] Function URL: \(functionURL.absoluteString)")
            
            // Create request
            var request = URLRequest(url: functionURL)
            request.httpMethod = "POST"
            request.setValue("Bearer \(supabaseKey)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            
            // Create payload
            let payload: [String: Any] = [
                "orderId": orderId.uuidString,
                "amount": amount,
                "phone": phone
            ]
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            
            // Make request
            let (data, response) = try await URLSession.shared.data(for: request)
            
            // Check response
            guard let httpResponse = response as? HTTPURLResponse else {
                throw AgrolinkError.serverError("Invalid response from server")
            }
            
            guard (200...299).contains(httpResponse.statusCode) else {
                throw AgrolinkError.serverError("Server returned status code: \(httpResponse.statusCode)")
            }
            
            // Decode response
            let result = try JSONDecoder().decode(PaymentInitResponse.self, from: data)
            print("✅ [SupabaseManager] Payment initialized successfully")
            return result
            
        } catch {
            print("❌ [SupabaseManager] Initialize payment error: \(error)")
            throw error
        }
    }
    
    /// Verify payment via Supabase Edge Function
    func verifyPayment(reference: String) async throws -> PaymentVerificationResponse {
        print("🔍 [SupabaseManager] Verifying payment: \(reference)")
        
        do {
            try networkMonitor.checkNetworkAvailability()
            
            // Build the function URL
            guard let functionURL = URL(string: "\(supabaseURL.absoluteString)/functions/v1/verify-payment") else {
                throw AgrolinkError.serverError("Invalid function URL")
            }
            
            // Create request
            var request = URLRequest(url: functionURL)
            request.httpMethod = "POST"
            request.setValue("Bearer \(supabaseKey)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            
            // Create payload
            let payload: [String: Any] = [
                "reference": reference
            ]
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            
            // Make request
            let (data, response) = try await URLSession.shared.data(for: request)
            
            // Check response
            guard let httpResponse = response as? HTTPURLResponse else {
                throw AgrolinkError.serverError("Invalid response from server")
            }
            
            guard (200...299).contains(httpResponse.statusCode) else {
                throw AgrolinkError.serverError("Server returned status code: \(httpResponse.statusCode)")
            }
            
            // Decode response
            let result = try JSONDecoder().decode(PaymentVerificationResponse.self, from: data)
            print("✅ [SupabaseManager] Payment verified successfully")
            return result
            
        } catch {
            print("❌ [SupabaseManager] Verify payment error: \(error)")
            throw error
        }
    }
}

// MARK: - Supporting Types

struct ListingFilters: Equatable {
    var produceType: String?
    var maxPrice: Double?
    var maxDistance: Double?
    var retailerLocation: GPSCoordinate?
    var verifiedOnly: Bool = false
    var readinessDateRange: ClosedRange<Date>?
}

// MARK: - Payment Response Models

struct PaymentInitResponse: Codable {
    let success: Bool
    let authorizationUrl: String?
    let accessCode: String?
    let reference: String?
    let message: String?
    
    enum CodingKeys: String, CodingKey {
        case success
        case authorizationUrl = "authorization_url"
        case accessCode = "access_code"
        case reference
        case message
    }
}

struct PaymentVerificationResponse: Codable {
    let success: Bool
    let status: String?
    let amount: Double?
    let reference: String?
    let message: String?
}
