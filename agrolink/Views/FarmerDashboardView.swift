//
//  FarmerDashboardView.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI
import ComposableArchitecture

struct FarmerDashboardView: View {
    let store: StoreOf<FarmerFeature>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            NavigationStack {
                ScrollView {
                    VStack(spacing: 24) {
                        // Dashboard Stats
                        if viewStore.isLoading && viewStore.listings.isEmpty {
                            // Show skeleton loading
                            VStack(spacing: 16) {
                                SkeletonDashboardCard()
                                SkeletonDashboardCard()
                            }
                            .padding(.horizontal)
                        } else {
                            VStack(spacing: 16) {
                                // Total Earnings Card
                                DashboardCard(
                                    title: "Total Earnings",
                                    value: formatCurrency(viewStore.dashboard.totalEarnings),
                                    icon: "dollarsign.circle.fill",
                                    color: .green
                                )
                                
                                // Active Listings Card
                                DashboardCard(
                                    title: "Active Listings",
                                    value: "\(viewStore.dashboard.activeListingsCount)",
                                    icon: "list.bullet.circle.fill",
                                    color: .blue
                                )
                            }
                            .padding(.horizontal)
                        }
                        
                        // Quick Actions
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Quick Actions")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            VStack(spacing: 12) {
                                Button {
                                    viewStore.send(.createListingTapped)
                                } label: {
                                    QuickActionButton(
                                        title: "Create New Listing",
                                        icon: "plus.circle",
                                        color: .green
                                    )
                                }
                                
                                NavigationLink(destination: FarmerAnalyticsView(store: store)) {
                                    QuickActionButton(
                                        title: "AI Analytics",
                                        icon: "sparkles",
                                        color: .purple
                                    )
                                }
                                
                                NavigationLink(destination: DemandAdsListView(store: store)) {
                                    QuickActionButton(
                                        title: "View Demand Ads",
                                        icon: "megaphone.fill",
                                        color: .orange
                                    )
                                }
                                
                                NavigationLink(destination: ListingsManagementView(store: store)) {
                                    QuickActionButton(
                                        title: "Manage Listings",
                                        icon: "list.bullet",
                                        color: .blue
                                    )
                                }
                                
                                NavigationLink(destination: FarmerProfileView(store: store)) {
                                    QuickActionButton(
                                        title: "Edit Profile",
                                        icon: "person.circle",
                                        color: .indigo
                                    )
                                }
                            }
                            .padding(.horizontal)
                        }
                        
                        // Recent Listings Preview
                        if !viewStore.listings.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Recent Listings")
                                    .font(.headline)
                                    .padding(.horizontal)
                                
                                ForEach(viewStore.listings.prefix(3)) { listing in
                                    ListingPreviewCard(listing: listing)
                                        .padding(.horizontal)
                                }
                                
                                if viewStore.listings.count > 3 {
                                    NavigationLink(destination: ListingsManagementView(store: store)) {
                                        Text("View All Listings")
                                            .font(.subheadline)
                                            .foregroundColor(.blue)
                                            .frame(maxWidth: .infinity)
                                            .padding()
                                    }
                                }
                            }
                        }
                    }
                    .padding(.vertical)
                }
                .navigationTitle("Dashboard")
                .onAppear {
                    viewStore.send(.onAppear)
                    // Request location permission early for better UX
                    LocationManager.shared.requestPermission()
                }
                .refreshable {
                    viewStore.send(.loadDashboard)
                    viewStore.send(.loadListings)
                }
                .overlay {
                    if viewStore.isLoading && viewStore.listings.isEmpty {
                        ProgressView()
                    }
                }
                .alert(
                    "Error",
                    isPresented: .constant(viewStore.errorMessage != nil),
                    presenting: viewStore.errorMessage
                ) { _ in
                    Button("OK") { }
                } message: { message in
                    Text(message)
                }
                .sheet(
                    store: store.scope(
                        state: \.$listing,
                        action: \.listing
                    )
                ) { listingStore in
                    NavigationStack {
                        ListingView(store: listingStore)
                            .toolbar {
                                ToolbarItem(placement: .cancellationAction) {
                                    Button("Cancel") {
                                        viewStore.send(.listing(.dismiss))
                                    }
                                }
                            }
                    }
                }
            }
        }
    }
    
    private func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "KES"
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: amount)) ?? "KES 0"
    }
}

// MARK: - Dashboard Card Component

struct DashboardCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundColor(color)
                .frame(width: 60)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

// MARK: - Quick Action Button Component

struct QuickActionButton: View {
    let title: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 40)
            
            Text(title)
                .font(.body)
                .foregroundColor(.primary)
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

// MARK: - Listing Preview Card Component

struct ListingPreviewCard: View {
    let listing: ProduceListing
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(listing.produceType)
                    .font(.headline)
                
                Spacer()
                
                StatusBadge(status: listing.status)
            }
            
            HStack {
                Label("\(Int(listing.quantity)) kg", systemImage: "scalemass")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Text("KES \(Int(listing.pricePerKg))/kg")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.green)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

// MARK: - Status Badge Component

struct StatusBadge: View {
    let status: VerificationStatus
    
    var body: some View {
        Text(status.rawValue.capitalized)
            .font(.caption)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(backgroundColor)
            .foregroundColor(.white)
            .cornerRadius(8)
    }
    
    private var backgroundColor: Color {
        switch status {
        case .pending:
            return .orange
        case .verified:
            return .green
        case .rejected:
            return .red
        }
    }
}

// MARK: - Listings Management View

struct ListingsManagementView: View {
    let store: StoreOf<FarmerFeature>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            List {
                ForEach(viewStore.listings) { listing in
                    NavigationLink(
                        destination: ListingDetailView(store: store, listing: listing)
                    ) {
                        ListingRow(listing: listing)
                    }
                }
            }
            .navigationTitle("My Listings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        viewStore.send(.createListingTapped)
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .refreshable {
                viewStore.send(.loadListings)
            }
            .overlay {
                if viewStore.listings.isEmpty && !viewStore.isLoading {
                    ContentUnavailableView(
                        "No Listings",
                        systemImage: "list.bullet.rectangle",
                        description: Text("Create your first listing to get started")
                    )
                }
            }
            .sheet(
                store: store.scope(
                    state: \.$listing,
                    action: \.listing
                )
            ) { listingStore in
                NavigationStack {
                    ListingView(store: listingStore)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Cancel") {
                                    viewStore.send(.listing(.dismiss))
                                }
                            }
                        }
                }
            }
        }
    }
}

// MARK: - Listing Row Component

struct ListingRow: View {
    let listing: ProduceListing
    
    var body: some View {
        HStack(spacing: 12) {
            // Thumbnail placeholder or first photo
            if let firstPhotoUrl = listing.photoUrls.first {
                AsyncImage(url: URL(string: firstPhotoUrl)) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Color.gray.opacity(0.3)
                }
                .frame(width: 60, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 60, height: 60)
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundColor(.gray)
                    }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(listing.produceType)
                        .font(.headline)
                    
                    Spacer()
                    
                    StatusBadge(status: listing.status)
                }
                
                HStack {
                    Label("\(Int(listing.quantity)) kg", systemImage: "scalemass")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text("KES \(Int(listing.pricePerKg))/kg")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.green)
                }
                
                Text("Ready: \(listing.readinessDate, style: .date)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Listing Detail View

struct ListingDetailView: View {
    let store: StoreOf<FarmerFeature>
    let listing: ProduceListing
    
    @State private var showDeleteConfirmation = false
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Photo Gallery
                    if !listing.photoUrls.isEmpty {
                        TabView {
                            ForEach(listing.photoUrls, id: \.self) { photoUrl in
                                AsyncImage(url: URL(string: photoUrl)) { image in
                                    image
                                        .resizable()
                                        .scaledToFit()
                                } placeholder: {
                                    ProgressView()
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 300)
                            }
                        }
                        .tabViewStyle(.page)
                        .frame(height: 300)
                        .background(Color.gray.opacity(0.1))
                    }
                    
                    VStack(alignment: .leading, spacing: 16) {
                        // Status Badge
                        HStack {
                            Spacer()
                            StatusBadge(status: listing.status)
                            Spacer()
                        }
                        
                        // Produce Information
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Produce Information")
                                .font(.headline)
                            
                            DetailRow(label: "Type", value: listing.produceType)
                            DetailRow(label: "Quantity", value: "\(Int(listing.quantity)) kg")
                            DetailRow(label: "Price per kg", value: "KES \(Int(listing.pricePerKg))")
                            DetailRow(label: "Total Value", value: "KES \(Int(listing.quantity * listing.pricePerKg))")
                            DetailRow(label: "Readiness Date", value: listing.readinessDate.formatted(date: .long, time: .omitted))
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(12)
                        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
                        
                        // Location Information
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Location")
                                .font(.headline)
                            
                            DetailRow(label: "Latitude", value: String(format: "%.6f", listing.location.latitude))
                            DetailRow(label: "Longitude", value: String(format: "%.6f", listing.location.longitude))
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(12)
                        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
                        
                        // Timestamps
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Listing Details")
                                .font(.headline)
                            
                            DetailRow(label: "Created", value: listing.createdAt.formatted(date: .long, time: .shortened))
                            DetailRow(label: "Last Updated", value: listing.updatedAt.formatted(date: .long, time: .shortened))
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(12)
                        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
                        
                        // Action Buttons
                        VStack(spacing: 12) {
                            Button {
                                viewStore.send(.editListingTapped(listing))
                            } label: {
                                HStack {
                                    Image(systemName: "pencil")
                                    Text("Edit Listing")
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                            }
                            
                            Button {
                                showDeleteConfirmation = true
                            } label: {
                                HStack {
                                    Image(systemName: "trash")
                                    Text("Delete Listing")
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Listing Details")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog(
                "Delete Listing",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    viewStore.send(.deleteListingTapped(listing.id))
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Are you sure you want to delete this listing? This action cannot be undone. All associated photos will also be deleted.")
            }
            .sheet(
                store: store.scope(
                    state: \.$listing,
                    action: \.listing
                )
            ) { formStore in
                NavigationStack {
                    ListingView(store: formStore)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Cancel") {
                                    viewStore.send(.listing(.dismiss))
                                }
                            }
                        }
                }
            }
        }
    }
}

// DetailRow is now in Views/Components/DetailRow.swift

#Preview {
    FarmerDashboardView(
        store: Store(initialState: FarmerFeature.State()) {
            FarmerFeature()
        }
    )
}
