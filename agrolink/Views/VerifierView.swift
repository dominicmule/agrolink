//
//  VerifierView.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI
import ComposableArchitecture

struct VerifierView: View {
    let store: StoreOf<VerifierFeature>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            NavigationStack {
                Group {
                    if viewStore.isLoading && viewStore.pendingListings.isEmpty {
                        // Show skeleton loading
                        List {
                            ForEach(0..<5, id: \.self) { _ in
                                SkeletonListItem()
                            }
                        }
                    } else if viewStore.pendingListings.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.green)
                            Text("No Pending Listings")
                                .font(.headline)
                            Text("All listings have been verified")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        List(viewStore.pendingListings) { listing in
                            NavigationLink {
                                VerificationDetailView(
                                    store: store,
                                    listing: listing
                                )
                            } label: {
                                PendingListingRow(listing: listing)
                            }
                        }
                    }
                }
                .navigationTitle("Verification")
                .onAppear {
                    viewStore.send(.onAppear)
                }
                .refreshable {
                    viewStore.send(.loadPendingListings)
                }
            }
        }
    }
}

// MARK: - Pending Listing Row

struct PendingListingRow: View {
    let listing: ProduceListing
    
    var body: some View {
        HStack(spacing: 12) {
            // Thumbnail
            if let firstPhotoUrl = listing.photoUrls.first {
                AsyncImage(url: URL(string: firstPhotoUrl)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                }
                .frame(width: 60, height: 60)
                .clipped()
                .cornerRadius(8)
            } else {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 60, height: 60)
                    .cornerRadius(8)
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundColor(.gray)
                    )
            }
            
            // Listing info
            VStack(alignment: .leading, spacing: 4) {
                Text(listing.produceType)
                    .font(.headline)
                
                Text("\(String(format: "%.0f", listing.quantity)) kg • KES \(String(format: "%.2f", listing.pricePerKg))/kg")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack(spacing: 4) {
                    Image(systemName: "clock.fill")
                        .font(.caption)
                    Text("Pending")
                        .font(.caption)
                }
                .foregroundColor(.orange)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Verification Detail View

struct VerificationDetailView: View {
    let store: StoreOf<VerifierFeature>
    let listing: ProduceListing
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Photos
                    if !listing.photoUrls.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(listing.photoUrls, id: \.self) { photoUrl in
                                    AsyncImage(url: URL(string: photoUrl)) { image in
                                        image
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                    } placeholder: {
                                        Rectangle()
                                            .fill(Color.gray.opacity(0.3))
                                            .overlay(ProgressView())
                                    }
                                    .frame(width: 300, height: 300)
                                    .clipped()
                                    .cornerRadius(12)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    // Listing details
                    VStack(alignment: .leading, spacing: 16) {
                        DetailSection(title: "Produce Information") {
                            DetailRow(label: "Type", value: listing.produceType)
                            DetailRow(label: "Quantity", value: "\(String(format: "%.0f", listing.quantity)) kg")
                            DetailRow(label: "Price", value: "KES \(String(format: "%.2f", listing.pricePerKg))/kg")
                            DetailRow(label: "Readiness Date", value: formatDate(listing.readinessDate))
                        }
                        
                        DetailSection(title: "Location") {
                            DetailRow(label: "Latitude", value: String(format: "%.6f", listing.location.latitude))
                            DetailRow(label: "Longitude", value: String(format: "%.6f", listing.location.longitude))
                        }
                        
                        DetailSection(title: "Status") {
                            HStack {
                                Image(systemName: "clock.fill")
                                    .foregroundColor(.orange)
                                Text("Pending Verification")
                                    .foregroundColor(.orange)
                                    .fontWeight(.semibold)
                            }
                        }
                        
                        // Rejection notes field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Rejection Notes (Optional)")
                                .font(.headline)
                            
                            TextEditor(text: viewStore.binding(
                                get: \.verificationNotes,
                                send: { .notesChanged($0) }
                            ))
                            .frame(height: 100)
                            .padding(8)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                            
                            Text("Add notes if rejecting this listing")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal)
                        
                        // Action buttons
                        HStack(spacing: 12) {
                            Button {
                                viewStore.send(.rejectTapped)
                            } label: {
                                HStack {
                                    Image(systemName: "xmark.circle.fill")
                                    Text("Reject")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                            }
                            .disabled(viewStore.isLoading)
                            
                            Button {
                                viewStore.send(.approveTapped)
                            } label: {
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                    Text("Approve")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.green)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                            }
                            .disabled(viewStore.isLoading)
                        }
                        .padding(.horizontal)
                        
                        if viewStore.isLoading {
                            HStack {
                                Spacer()
                                ProgressView()
                                    .padding()
                                Spacer()
                            }
                        }
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Verify Listing")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                viewStore.send(.listingSelected(listing))
            }
            .onChange(of: viewStore.selectedListing) { oldValue, newValue in
                if newValue == nil && oldValue != nil {
                    // Verification completed, dismiss view
                    dismiss()
                }
            }
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

// MARK: - Detail Components

struct DetailSection<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 8) {
                content
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(10)
        }
        .padding(.horizontal)
    }
}

// DetailRow is now in Views/Components/DetailRow.swift
