//
//  VerifierFeature.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation
import ComposableArchitecture

@Reducer
struct VerifierFeature {
    struct State: Equatable {
        var verifierId: UUID? // Authenticated verifier ID
        var pendingListings: [ProduceListing] = []
        var selectedListing: ProduceListing?
        var verificationNotes: String = ""
        var isLoading: Bool = false
    }
    
    enum Action {
        case onAppear
        case loadPendingListings
        case listingsLoaded([ProduceListing])
        case listingSelected(ProduceListing)
        case notesChanged(String)
        case approveTapped
        case rejectTapped
        case verificationCompleted(Verification)
    }
    
    @Dependency(\.supabaseManager) var supabaseManager
    
    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .onAppear:
                return .send(.loadPendingListings)
                
            case .loadPendingListings:
                state.isLoading = true
                return .run { send in
                    do {
                        // Fetch listings with pending status
                        let filters = ListingFilters(verifiedOnly: false)
                        let allListings = try await supabaseManager.fetchListings(filters: filters)
                        let pendingListings = allListings.filter { $0.status == .pending }
                        await send(.listingsLoaded(pendingListings))
                    } catch {
                        print("❌ [VerifierFeature] Error loading pending listings: \(error)")
                        await send(.listingsLoaded([]))
                    }
                }
                
            case let .listingsLoaded(listings):
                state.isLoading = false
                state.pendingListings = listings
                return .none
                
            case let .listingSelected(listing):
                state.selectedListing = listing
                state.verificationNotes = ""
                return .none
                
            case let .notesChanged(notes):
                state.verificationNotes = InputSanitizer.sanitizeNotes(notes)
                return .none
                
            case .approveTapped:
                guard let listing = state.selectedListing else {
                    return .none
                }
                
                guard let verifierId = state.verifierId else {
                    state.isLoading = false
                    print("❌ [VerifierFeature] Verifier ID not found")
                    return .none
                }
                
                state.isLoading = true
                return .run { send in
                    do {
                        // Create verification record
                        let verification = Verification(
                            id: UUID(),
                            listingId: listing.id,
                            verifierId: verifierId,
                            status: .verified,
                            notes: nil,
                            timestamp: Date()
                        )
                        let createdVerification = try await supabaseManager.createVerification(verification)
                        
                        // Update listing status
                        var updatedListing = listing
                        updatedListing.status = .verified
                        updatedListing.updatedAt = Date()
                        _ = try await supabaseManager.updateListing(updatedListing)
                        
                        print("✅ [VerifierFeature] Listing approved: \(listing.id)")
                        await send(.verificationCompleted(createdVerification))
                    } catch {
                        print("❌ [VerifierFeature] Error approving listing: \(error)")
                        await send(.loadPendingListings)
                    }
                }
                
            case .rejectTapped:
                guard let listing = state.selectedListing else {
                    return .none
                }
                
                guard let verifierId = state.verifierId else {
                    state.isLoading = false
                    print("❌ [VerifierFeature] Verifier ID not found")
                    return .none
                }
                
                let notes = state.verificationNotes.isEmpty ? nil : state.verificationNotes
                state.isLoading = true
                
                return .run { [notes] send in
                    do {
                        // Create verification record with rejection notes
                        let verification = Verification(
                            id: UUID(),
                            listingId: listing.id,
                            verifierId: verifierId,
                            status: .rejected,
                            notes: notes,
                            timestamp: Date()
                        )
                        let createdVerification = try await supabaseManager.createVerification(verification)
                        
                        // Update listing status
                        var updatedListing = listing
                        updatedListing.status = .rejected
                        updatedListing.updatedAt = Date()
                        _ = try await supabaseManager.updateListing(updatedListing)
                        
                        print("✅ [VerifierFeature] Listing rejected: \(listing.id)")
                        await send(.verificationCompleted(createdVerification))
                    } catch {
                        print("❌ [VerifierFeature] Error rejecting listing: \(error)")
                        await send(.loadPendingListings)
                    }
                }
                
            case .verificationCompleted:
                state.isLoading = false
                state.selectedListing = nil
                state.verificationNotes = ""
                return .send(.loadPendingListings)
            }
        }
    }
}
