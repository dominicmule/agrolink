//
//  RetailerListingDetailView.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI
import ComposableArchitecture

struct RetailerListingDetailView: View {
    let store: StoreOf<RetailerFeature>
    let listing: ProduceListing
    
    @State private var selectedPhotoIndex = 0
    @State private var farmerDetails: User?
    @State private var isLoadingFarmer = true
    @State private var farmerLoadError: String?
    @State private var showCheckout = false
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Photo gallery
                    if !listing.photoUrls.isEmpty {
                        TabView(selection: $selectedPhotoIndex) {
                            ForEach(Array(listing.photoUrls.enumerated()), id: \.offset) { index, photoUrl in
                                AsyncImage(url: URL(string: photoUrl)) { image in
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
                                .frame(height: 300)
                                .clipped()
                                .tag(index)
                            }
                        }
                        .frame(height: 300)
                        .tabViewStyle(.page)
                        .indexViewStyle(.page(backgroundDisplayMode: .always))
                    }
                    
                    VStack(alignment: .leading, spacing: 16) {
                        // Verification status
                        HStack {
                            if listing.status == .verified {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.seal.fill")
                                        .foregroundColor(.blue)
                                    Text("Verified Listing")
                                        .fontWeight(.semibold)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(8)
                            } else if listing.status == .pending {
                                HStack(spacing: 6) {
                                    Image(systemName: "clock.fill")
                                        .foregroundColor(.orange)
                                    Text("Pending Verification")
                                        .fontWeight(.semibold)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.orange.opacity(0.1))
                                .foregroundColor(.orange)
                                .cornerRadius(8)
                            }
                            Spacer()
                        }
                        
                        // Produce details
                        VStack(alignment: .leading, spacing: 8) {
                            Text(listing.produceType)
                                .font(.title)
                                .fontWeight(.bold)
                            
                            HStack {
                                Text("KES \(String(format: "%.2f", listing.pricePerKg))")
                                    .font(.title2)
                                    .foregroundColor(.green)
                                    .fontWeight(.semibold)
                                Text("per kg")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            
                            Text("\(String(format: "%.0f", listing.quantity)) kg available")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        
                        Divider()
                        
                        // Readiness date
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Ready By", systemImage: "calendar")
                                .font(.headline)
                            Text(listing.readinessDate, style: .date)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        
                        Divider()
                        
                        // Location
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Location", systemImage: "location.fill")
                                .font(.headline)
                            
                            // Show distance if retailer location is available
                            if let retailerLocation = viewStore.retailerLocation {
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.left.and.right")
                                        .font(.caption)
                                        .foregroundColor(.blue)
                                    Text("Distance:")
                                        .fontWeight(.medium)
                                    Text(listing.location.formattedDistance(to: retailerLocation))
                                        .foregroundColor(.blue)
                                        .fontWeight(.semibold)
                                }
                                .padding(.vertical, 4)
                            }
                            
                            Text("Latitude: \(String(format: "%.6f", listing.location.latitude))")
                                .font(.body)
                                .foregroundColor(.secondary)
                            Text("Longitude: \(String(format: "%.6f", listing.location.longitude))")
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        
                        Divider()
                        
                        // Farmer details
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Farmer Details", systemImage: "person.fill")
                                .font(.headline)
                            
                            if isLoadingFarmer {
                                HStack {
                                    ProgressView()
                                    Text("Loading farmer details...")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            } else if let farmer = farmerDetails {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text("Name:")
                                            .fontWeight(.medium)
                                        Text(farmer.fullName)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    HStack {
                                        Text("Phone:")
                                            .fontWeight(.medium)
                                        Text(farmer.phone)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    if let farmLocation = farmer.farmLocation {
                                        HStack {
                                            Text("Farm Location:")
                                                .fontWeight(.medium)
                                            Text("(\(String(format: "%.4f", farmLocation.latitude)), \(String(format: "%.4f", farmLocation.longitude)))")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                }
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                            } else if let error = farmerLoadError {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Error loading farmer details")
                                        .font(.caption)
                                        .foregroundColor(.red)
                                    Text(error)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                    Button("Retry") {
                                        Task {
                                            await loadFarmerDetails()
                                        }
                                    }
                                    .font(.caption)
                                    .buttonStyle(.bordered)
                                }
                            } else {
                                Text("Unable to load farmer details")
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                        
                        // Buy Now button
                        if listing.status == .verified && listing.quantity > 0 {
                            Button {
                                showCheckout = true
                            } label: {
                                HStack {
                                    Image(systemName: "cart.fill")
                                    Text("Buy Now")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                            }
                        }
                        
                        // Contact button
                        if let farmer = farmerDetails {
                            Button {
                                viewStore.send(.contactFarmerTapped(farmer.phone))
                            } label: {
                                HStack {
                                    Image(systemName: "phone.fill")
                                    Text("Contact Farmer")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.green)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Listing Details")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await loadFarmerDetails()
            }
            .sheet(isPresented: $showCheckout) {
                if let retailerId = viewStore.retailerId {
                    CheckoutView(
                        store: Store(
                            initialState: CheckoutFeature.State(
                                listing: listing,
                                retailerId: retailerId
                            )
                        ) {
                            CheckoutFeature()
                        }
                    )
                }
            }
        }
    }
    
    private func loadFarmerDetails() async {
        isLoadingFarmer = true
        farmerLoadError = nil
        do {
            farmerDetails = try await SupabaseManager.shared.fetchUser(id: listing.farmerId)
        } catch {
            let errorMessage = error.localizedDescription
            print("❌ [RetailerListingDetailView] Error loading farmer: \(errorMessage)")
            farmerLoadError = "Unable to load farmer details: \(errorMessage)"
        }
        isLoadingFarmer = false
    }
}
