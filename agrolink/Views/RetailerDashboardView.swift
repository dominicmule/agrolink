//
//  RetailerDashboardView.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI
import ComposableArchitecture

struct RetailerDashboardView: View {
    let store: StoreOf<RetailerFeature>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Header
                        Text("Recommended Produce")
                            .font(.title2)
                            .fontWeight(.bold)
                            .padding(.horizontal)
                        
                        // Recommended listings
                        if viewStore.dashboard.recommendedListings.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "leaf.fill")
                                    .font(.system(size: 50))
                                    .foregroundColor(.gray)
                                Text("No recommendations available")
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                        } else {
                            ForEach(viewStore.dashboard.recommendedListings) { listing in
                                ListingCardView(listing: listing)
                                    .padding(.horizontal)
                                    .onTapGesture {
                                        viewStore.send(.listingSelected(listing))
                                    }
                            }
                        }
                        
                        // Quick Actions Section
                        VStack(spacing: 12) {
                            // Create Demand Ad Button
                            Button {
                                viewStore.send(.createDemandAdTapped)
                            } label: {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                    Text("Create Demand Ad")
                                        .fontWeight(.semibold)
                                    Spacer()
                                }
                                .padding()
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                            }
                            
                            // View My Demand Ads
                            NavigationLink {
                                MyDemandAdsView(store: store)
                            } label: {
                                HStack {
                                    Image(systemName: "megaphone.fill")
                                    Text("My Demand Ads")
                                        .fontWeight(.semibold)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                }
                                .padding()
                                .background(Color.orange)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                            }
                            
                            // Navigation to marketplace
                            NavigationLink {
                                MarketplaceView(store: store)
                            } label: {
                                HStack {
                                    Text("Browse All Listings")
                                        .fontWeight(.semibold)
                                    Spacer()
                                    Image(systemName: "arrow.right")
                                }
                                .padding()
                                .background(Color.green)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.vertical)
                }
                .navigationTitle("Dashboard")
                .onAppear {
                    viewStore.send(.onAppear)
                }
                .refreshable {
                    viewStore.send(.loadDashboard)
                }
                .sheet(isPresented: viewStore.binding(
                    get: { $0.demandAdFormState != nil },
                    send: { _ in .dismissDemandAdForm }
                )) {
                    DemandAdFormView(store: store)
                }
            }
        }
    }
}

// MARK: - Listing Card Component

struct ListingCardView: View {
    let listing: ProduceListing
    var retailerLocation: GPSCoordinate? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Photo
            if let firstPhotoUrl = listing.photoUrls.first {
                AsyncImage(url: URL(string: firstPhotoUrl)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .overlay(
                            ProgressView()
                        )
                }
                .frame(height: 200)
                .clipped()
                .cornerRadius(10)
            }
            
            // Produce details
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(listing.produceType)
                        .font(.headline)
                    
                    Text("KES \(String(format: "%.2f", listing.pricePerKg))/kg")
                        .font(.subheadline)
                        .foregroundColor(.green)
                    
                    Text("\(String(format: "%.0f", listing.quantity)) kg available")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Verification badge
                if listing.status == .verified {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundColor(.blue)
                        Text("Verified")
                            .font(.caption)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(8)
                }
            }
            
            // Location info with distance
            HStack(spacing: 4) {
                Image(systemName: "location.fill")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if let retailerLocation = retailerLocation {
                    Text(listing.location.formattedDistance(to: retailerLocation))
                        .font(.caption)
                        .foregroundColor(.blue)
                        .fontWeight(.medium)
                    Text("away")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    Text("Lat: \(String(format: "%.4f", listing.location.latitude)), Lon: \(String(format: "%.4f", listing.location.longitude))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}
