//
//  MarketplaceView.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI
import ComposableArchitecture

struct MarketplaceView: View {
    let store: StoreOf<RetailerFeature>
    @State private var showFilters = false
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            VStack(spacing: 0) {
                // Filter bar
                HStack {
                    Button {
                        showFilters.toggle()
                    } label: {
                        HStack {
                            Image(systemName: "line.3.horizontal.decrease.circle")
                            Text("Filters")
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.blue.opacity(0.1))
                        .foregroundColor(.blue)
                        .cornerRadius(8)
                    }
                    
                    // Location button
                    Button {
                        viewStore.send(.captureRetailerLocation)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: viewStore.retailerLocation != nil ? "location.fill" : "location")
                            if viewStore.retailerLocation != nil {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.caption)
                                    .foregroundColor(.green)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.green.opacity(0.1))
                        .foregroundColor(.green)
                        .cornerRadius(8)
                    }
                    
                    Spacer()
                    
                    // Active filter indicators
                    if viewStore.filters.verifiedOnly {
                        Text("Verified Only")
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.1))
                            .foregroundColor(.blue)
                            .cornerRadius(6)
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                
                Divider()
                
                // Listings
                if viewStore.marketplace.isLoading && viewStore.marketplace.listings.isEmpty {
                    // Show skeleton loading for initial load
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(0..<3, id: \.self) { _ in
                                SkeletonListingCard()
                                    .padding(.horizontal)
                            }
                        }
                        .padding(.vertical)
                    }
                } else if viewStore.marketplace.listings.isEmpty {
                    VStack(spacing: 12) {
                        Spacer()
                        Image(systemName: "tray")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        Text("No listings found")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Text("Try adjusting your filters")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(viewStore.marketplace.listings) { listing in
                                NavigationLink {
                                    RetailerListingDetailView(
                                        store: store,
                                        listing: listing
                                    )
                                } label: {
                                    ListingCardView(
                                        listing: listing,
                                        retailerLocation: viewStore.retailerLocation
                                    )
                                    .padding(.horizontal)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.vertical)
                    }
                }
            }
            .navigationTitle("Marketplace")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable {
                viewStore.send(.loadMarketplace)
            }
            .sheet(isPresented: $showFilters) {
                FilterView(
                    filters: viewStore.binding(
                        get: \.filters,
                        send: RetailerFeature.Action.filterChanged
                    )
                )
            }
        }
    }
}

// MARK: - Filter View

struct FilterView: View {
    @Binding var filters: ListingFilters
    @Environment(\.dismiss) var dismiss
    
    @State private var produceType: String = ""
    @State private var maxPrice: String = ""
    @State private var maxDistance: String = ""
    @State private var verifiedOnly: Bool = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Produce Type") {
                    Picker("Select Produce", selection: $produceType) {
                        Text("All").tag("")
                        Text("Mangoes").tag("Mangoes")
                        Text("Pixies").tag("Pixies")
                    }
                }
                
                Section("Price") {
                    HStack {
                        Text("Max Price (KES/kg)")
                        Spacer()
                        TextField("0.00", text: $maxPrice)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                    }
                }
                
                Section {
                    HStack {
                        Text("Max Distance (km)")
                        Spacer()
                        TextField("e.g., 50", text: $maxDistance)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                    }
                    
                    Text("Filter listings by distance from your location")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } header: {
                    Text("Location")
                }
                
                Section("Verification") {
                    Toggle("Verified Only", isOn: $verifiedOnly)
                }
                
                Section {
                    Button("Apply Filters") {
                        applyFilters()
                        dismiss()
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundColor(.blue)
                    
                    Button("Clear All") {
                        clearFilters()
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundColor(.red)
                }
            }
            .navigationTitle("Filter Listings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                loadCurrentFilters()
            }
        }
    }
    
    private func loadCurrentFilters() {
        produceType = filters.produceType ?? ""
        maxPrice = filters.maxPrice.map { String(format: "%.2f", $0) } ?? ""
        maxDistance = filters.maxDistance.map { String(format: "%.0f", $0) } ?? ""
        verifiedOnly = filters.verifiedOnly
    }
    
    private func applyFilters() {
        var newFilters = ListingFilters()
        
        if !produceType.isEmpty {
            newFilters.produceType = produceType
        }
        
        if let price = Double(maxPrice), price > 0 {
            newFilters.maxPrice = price
        }
        
        if let distance = Double(maxDistance), distance > 0 {
            newFilters.maxDistance = distance
        }
        
        newFilters.verifiedOnly = verifiedOnly
        
        // Preserve retailer location from existing filters
        newFilters.retailerLocation = filters.retailerLocation
        
        filters = newFilters
    }
    
    private func clearFilters() {
        produceType = ""
        maxPrice = ""
        maxDistance = ""
        verifiedOnly = false
        
        // Preserve retailer location when clearing filters
        var clearedFilters = ListingFilters()
        clearedFilters.retailerLocation = filters.retailerLocation
        filters = clearedFilters
    }
}
