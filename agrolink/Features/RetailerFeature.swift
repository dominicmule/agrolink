//
//  RetailerFeature.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation
import ComposableArchitecture
import UIKit

@Reducer
struct RetailerFeature {
    struct State: Equatable {
        var retailerId: UUID? // Authenticated retailer ID
        var dashboard: DashboardState = .init()
        var marketplace: MarketplaceState = .init()
        var selectedListing: ProduceListing?
        var filters: ListingFilters = .init()
        var retailerLocation: GPSCoordinate?
        var demandAdFormState: DemandAdFormState?
        var isCreatingDemandAd: Bool = false
        var myDemandAds: [DemandAd] = []
        var isLoadingDemandAds: Bool = false
    }
    
    enum Action {
        case onAppear
        case loadDashboard
        case dashboardLoaded([ProduceListing])
        case loadMarketplace
        case marketplaceLoaded([ProduceListing])
        case filterChanged(ListingFilters)
        case captureRetailerLocation
        case retailerLocationCaptured(GPSCoordinate)
        case listingSelected(ProduceListing)
        case contactFarmerTapped(String)
        case createDemandAdTapped
        case dismissDemandAdForm
        case demandAdFormAction(DemandAdFormAction)
        case demandAdCreated(DemandAd)
        case loadMyDemandAds
        case myDemandAdsLoaded([DemandAd])
        case deleteDemandAdTapped(UUID)
        case demandAdDeleted(UUID)
    }
    
    enum DemandAdFormAction {
        case produceTypeChanged(String)
        case quantityChanged(String)
        case minPriceChanged(String)
        case maxPriceChanged(String)
        case submitTapped
        case errorOccurred(String)
    }
    
    struct DemandAdFormState: Equatable {
        var produceType: String = ""
        var quantity: String = ""
        var minPrice: String = ""
        var maxPrice: String = ""
        var isLoading: Bool = false
        var errorMessage: String?
    }
    
    struct DashboardState: Equatable {
        var recommendedListings: [ProduceListing] = []
    }
    
    struct MarketplaceState: Equatable {
        var listings: [ProduceListing] = []
        var isLoading: Bool = false
    }
    
    @Dependency(\.supabaseManager) var supabaseManager
    @Dependency(\.locationManager) var locationManager
    
    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .onAppear:
                return .merge(
                    .send(.loadDashboard),
                    .send(.loadMarketplace)
                )
                
            case .loadDashboard:
                state.dashboard.recommendedListings = []
                return .run { send in
                    do {
                        // Fetch verified listings, prioritize by creation date
                        let listings = try await supabaseManager.fetchListings(filters: ListingFilters(verifiedOnly: true))
                        await send(.dashboardLoaded(listings))
                    } catch {
                        print("❌ [RetailerFeature] Error loading dashboard: \(error.localizedDescription)")
                    }
                }
                
            case let .dashboardLoaded(listings):
                // Show top 10 most recent verified listings as recommendations
                state.dashboard.recommendedListings = Array(listings.prefix(10))
                return .none
                
            case .loadMarketplace:
                state.marketplace.isLoading = true
                
                // Update filters with retailer location if available
                var filters = state.filters
                if let retailerLocation = state.retailerLocation {
                    filters.retailerLocation = retailerLocation
                }
                
                return .run { send in
                    do {
                        var listings = try await supabaseManager.fetchListings(filters: filters)
                        
                        // Apply distance filtering if retailer location and maxDistance are set
                        if let retailerLocation = filters.retailerLocation,
                           let maxDistance = filters.maxDistance {
                            listings = listings.filter { listing in
                                let distance = retailerLocation.distance(to: listing.location)
                                return distance <= maxDistance
                            }
                        }
                        
                        await send(.marketplaceLoaded(listings))
                    } catch {
                        print("❌ [RetailerFeature] Error loading marketplace: \(error.localizedDescription)")
                        await send(.marketplaceLoaded([]))
                    }
                }
                
            case let .marketplaceLoaded(listings):
                state.marketplace.isLoading = false
                state.marketplace.listings = listings
                return .none
                
            case .captureRetailerLocation:
                return .run { send in
                    do {
                        let location = try await locationManager.getCurrentLocation()
                        await send(.retailerLocationCaptured(location))
                    } catch {
                        print("❌ [RetailerFeature] Error capturing location: \(error.localizedDescription)")
                    }
                }
                
            case let .retailerLocationCaptured(location):
                state.retailerLocation = location
                // Reload marketplace with new location
                return .send(.loadMarketplace)
                
            case let .filterChanged(newFilters):
                state.filters = newFilters
                return .send(.loadMarketplace)
                
            case let .listingSelected(listing):
                state.selectedListing = listing
                return .none
                
            case let .contactFarmerTapped(phoneNumber):
                // Open phone dialer with farmer's phone number
                if let url = URL(string: "tel://\(phoneNumber)") {
                    UIApplication.shared.open(url)
                }
                return .none
                
            case .createDemandAdTapped:
                state.demandAdFormState = DemandAdFormState()
                return .none
                
            case .dismissDemandAdForm:
                state.demandAdFormState = nil
                return .none
                
            case .demandAdFormAction(.produceTypeChanged(let type)):
                state.demandAdFormState?.produceType = type
                return .none
                
            case .demandAdFormAction(.quantityChanged(let quantity)):
                state.demandAdFormState?.quantity = quantity
                return .none
                
            case .demandAdFormAction(.minPriceChanged(let price)):
                state.demandAdFormState?.minPrice = price
                return .none
                
            case .demandAdFormAction(.maxPriceChanged(let price)):
                state.demandAdFormState?.maxPrice = price
                return .none
                
            case .demandAdFormAction(.submitTapped):
                guard var formState = state.demandAdFormState else { return .none }
                
                // Validate inputs
                guard !formState.produceType.isEmpty else {
                    return .send(.demandAdFormAction(.errorOccurred("Please enter produce type")))
                }
                
                guard let quantity = Double(formState.quantity), quantity > 0 else {
                    return .send(.demandAdFormAction(.errorOccurred("Please enter valid quantity")))
                }
                
                guard let minPrice = Double(formState.minPrice), minPrice > 0 else {
                    return .send(.demandAdFormAction(.errorOccurred("Please enter valid minimum price")))
                }
                
                guard let maxPrice = Double(formState.maxPrice), maxPrice > 0 else {
                    return .send(.demandAdFormAction(.errorOccurred("Please enter valid maximum price")))
                }
                
                guard minPrice <= maxPrice else {
                    return .send(.demandAdFormAction(.errorOccurred("Minimum price must be less than or equal to maximum price")))
                }
                
                formState.isLoading = true
                state.demandAdFormState = formState
                
                return .run { [retailerId = state.retailerId] send in
                    do {
                        guard let retailerId = retailerId else {
                            await send(.demandAdFormAction(.errorOccurred("User not authenticated. Please sign in again.")))
                            return
                        }
                        
                        // Create demand ad
                        let demandAd = DemandAd(
                            id: UUID(),
                            retailerId: retailerId,
                            produceType: formState.produceType,
                            quantity: quantity,
                            priceRange: PriceRange(min: minPrice, max: maxPrice),
                            preferredLocation: nil, // Optional for MVP
                            createdAt: Date()
                        )
                        
                        let createdAd = try await supabaseManager.createDemandAd(demandAd)
                        await send(.demandAdCreated(createdAd))
                    } catch {
                        await send(.demandAdFormAction(.errorOccurred(error.localizedDescription)))
                    }
                }
                
            case .demandAdFormAction(.errorOccurred(let message)):
                state.demandAdFormState?.isLoading = false
                state.demandAdFormState?.errorMessage = message
                return .none
                
            case .demandAdCreated:
                state.demandAdFormState = nil
                state.isCreatingDemandAd = false
                // Reload demand ads to show the newly created one
                return .send(.loadMyDemandAds)
                
            case .loadMyDemandAds:
                state.isLoadingDemandAds = true
                return .run { [retailerId = state.retailerId] send in
                    do {
                        guard let retailerId = retailerId else {
                            return
                        }
                        
                        // Fetch all demand ads and filter by retailer ID
                        let allDemandAds = try await supabaseManager.fetchDemandAds()
                        let myAds = allDemandAds.filter { $0.retailerId == retailerId }
                        await send(.myDemandAdsLoaded(myAds))
                    } catch {
                        print("❌ [RetailerFeature] Error loading demand ads: \(error.localizedDescription)")
                        await send(.myDemandAdsLoaded([]))
                    }
                }
                
            case let .myDemandAdsLoaded(demandAds):
                state.isLoadingDemandAds = false
                state.myDemandAds = demandAds
                return .none
                
            case let .deleteDemandAdTapped(id):
                return .run { send in
                    do {
                        try await supabaseManager.deleteDemandAd(id: id)
                        await send(.demandAdDeleted(id))
                    } catch {
                        print("❌ [RetailerFeature] Error deleting demand ad: \(error.localizedDescription)")
                    }
                }
                
            case let .demandAdDeleted(id):
                state.myDemandAds.removeAll { $0.id == id }
                return .none
            }
        }
    }
}
