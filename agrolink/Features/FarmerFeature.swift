//
//  FarmerFeature.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation
import ComposableArchitecture

@Reducer
struct FarmerFeature {
    struct State: Equatable {
        var dashboard: DashboardState = .init()
        var listings: [ProduceListing] = []
        var profile: User?
        var selectedListing: ProduceListing?
        @PresentationState var listing: ListingFeature.State?
        var demandAds: [DemandAd] = []
        var isLoadingDemandAds: Bool = false
        var isLoading: Bool = false
        var errorMessage: String?
    }
    
    enum Action {
        case onAppear
        case loadDashboard
        case dashboardLoaded(DashboardData)
        case loadListings
        case listingsLoaded([ProduceListing])
        case createListingTapped
        case editListingTapped(ProduceListing)
        case listing(PresentationAction<ListingFeature.Action>)
        case listingCreated(ProduceListing)
        case listingUpdated(ProduceListing)
        case deleteListingTapped(UUID)
        case listingDeleted(UUID)
        case listingSelected(ProduceListing?)
        case loadDemandAds
        case demandAdsLoaded([DemandAd])
        case errorOccurred(String)
    }
    
    struct DashboardState: Equatable {
        var totalEarnings: Double = 0
        var activeListingsCount: Int = 0
    }
    
    struct DashboardData: Equatable {
        let totalEarnings: Double
        let activeListingsCount: Int
    }
    
    @Dependency(\.supabaseManager) var supabaseManager
    
    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .listing(.presented(.listingCreated(let listing))):
                return .send(.listingCreated(listing))
                
            case .listing(.presented(.listingUpdated(let listing))):
                return .send(.listingUpdated(listing))
                
            case .listing:
                return .none
                
            case .onAppear:
                return .merge(
                    .send(.loadDashboard),
                    .send(.loadListings)
                )
                
            case .loadDashboard:
                state.isLoading = true
                return .run { [profile = state.profile] send in
                    do {
                        guard let farmerId = profile?.id else {
                            await send(.errorOccurred("User profile not found"))
                            return
                        }
                        
                        // Fetch farmer's listings to calculate dashboard data
                        let listings = try await supabaseManager.fetchListings(farmerId: farmerId)
                        
                        // Calculate total earnings (this would typically come from completed transactions)
                        // For MVP, we'll calculate potential earnings from active listings
                        let totalEarnings = listings
                            .filter { $0.status == .verified }
                            .reduce(0.0) { $0 + ($1.quantity * $1.pricePerKg) }
                        
                        let activeListingsCount = listings.filter { $0.status != .rejected }.count
                        
                        let dashboardData = DashboardData(
                            totalEarnings: totalEarnings,
                            activeListingsCount: activeListingsCount
                        )
                        
                        await send(.dashboardLoaded(dashboardData))
                    } catch {
                        await send(.errorOccurred(error.localizedDescription))
                    }
                }
                
            case let .dashboardLoaded(data):
                state.isLoading = false
                state.dashboard.totalEarnings = data.totalEarnings
                state.dashboard.activeListingsCount = data.activeListingsCount
                return .none
                
            case .loadListings:
                state.isLoading = true
                return .run { [profile = state.profile] send in
                    do {
                        guard let farmerId = profile?.id else {
                            await send(.errorOccurred("User profile not found"))
                            return
                        }
                        
                        let listings = try await supabaseManager.fetchListings(farmerId: farmerId)
                        await send(.listingsLoaded(listings))
                    } catch {
                        await send(.errorOccurred(error.localizedDescription))
                    }
                }
                
            case let .listingsLoaded(listings):
                state.isLoading = false
                state.listings = listings
                return .none
                
            case .createListingTapped:
                guard let farmerId = state.profile?.id else {
                    state.errorMessage = "User profile not found. Please sign in again."
                    return .none
                }
                state.listing = ListingFeature.State(mode: .create, farmerId: farmerId)
                return .none
                
            case let .editListingTapped(listing):
                state.listing = ListingFeature.State(mode: .edit(listing), farmerId: listing.farmerId)
                return .none
                
            case let .listingCreated(listing):
                state.listing = nil
                state.listings.insert(listing, at: 0)
                return .send(.loadDashboard)
                
            case let .listingUpdated(listing):
                state.listing = nil
                if let index = state.listings.firstIndex(where: { $0.id == listing.id }) {
                    state.listings[index] = listing
                }
                state.selectedListing = nil
                return .send(.loadDashboard)
                
            case let .deleteListingTapped(id):
                return .run { [listings = state.listings] send in
                    do {
                        // Find the listing to get photo URLs
                        guard let listing = listings.first(where: { $0.id == id }) else {
                            await send(.errorOccurred("Listing not found"))
                            return
                        }
                        
                        // Delete all associated photos first
                        for photoUrl in listing.photoUrls {
                            do {
                                try await supabaseManager.deletePhoto(url: photoUrl)
                            } catch {
                                // Log error but continue with deletion
                                print("⚠️ [FarmerFeature] Failed to delete photo: \(photoUrl), error: \(error)")
                            }
                        }
                        
                        // Delete the listing from database
                        try await supabaseManager.deleteListing(id: id)
                        await send(.listingDeleted(id))
                    } catch {
                        await send(.errorOccurred(error.localizedDescription))
                    }
                }
                
            case let .listingDeleted(id):
                state.listings.removeAll { $0.id == id }
                return .send(.loadDashboard)
                
            case let .listingSelected(listing):
                state.selectedListing = listing
                return .none
                
            case .loadDemandAds:
                state.isLoadingDemandAds = true
                return .run { send in
                    do {
                        let demandAds = try await supabaseManager.fetchDemandAds()
                        await send(.demandAdsLoaded(demandAds))
                    } catch {
                        await send(.errorOccurred(error.localizedDescription))
                    }
                }
                
            case let .demandAdsLoaded(demandAds):
                state.isLoadingDemandAds = false
                state.demandAds = demandAds
                return .none
                
            case let .errorOccurred(message):
                state.isLoading = false
                state.isLoadingDemandAds = false
                state.errorMessage = message
                return .none
            }
        }
        .ifLet(\.$listing, action: \.listing) {
            ListingFeature()
        }
    }
}
