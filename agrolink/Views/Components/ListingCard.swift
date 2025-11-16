//
//  ListingCard.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI

/// A reusable card component for displaying produce listings in the marketplace
struct ListingCard: View {
    let listing: ProduceListing
    let showVerificationBadge: Bool
    let onTap: (() -> Void)?
    
    init(
        listing: ProduceListing,
        showVerificationBadge: Bool = true,
        onTap: (() -> Void)? = nil
    ) {
        self.listing = listing
        self.showVerificationBadge = showVerificationBadge
        self.onTap = onTap
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Image Section
            imageSection
            
            // Content Section
            VStack(alignment: .leading, spacing: 8) {
                // Header with produce type and verification badge
                HStack {
                    Text(listing.produceType)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if showVerificationBadge {
                        VerificationBadge(status: listing.status, size: .small)
                    }
                }
                
                // Price
                Text("KES \(listing.pricePerKg, specifier: "%.2f")/kg")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(.green)
                
                // Quantity
                HStack(spacing: 4) {
                    Image(systemName: "scalemass")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(listing.quantity, specifier: "%.0f") kg available")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                // Readiness date
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("Ready: \(listing.readinessDate, style: .date)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .padding(12)
        }
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
        .onTapGesture {
            onTap?()
        }
    }
    
    @ViewBuilder
    private var imageSection: some View {
        if let firstPhotoUrl = listing.photoUrls.first {
            CachedAsyncImage(url: firstPhotoUrl) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(height: 180)
                    .clipped()
            } placeholder: {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 180)
                    .overlay {
                        ProgressView()
                    }
            }
            .cornerRadius(12, corners: [.topLeft, .topRight])
        } else {
            Rectangle()
                .fill(Color.gray.opacity(0.2))
                .frame(height: 180)
                .overlay {
                    VStack(spacing: 8) {
                        Image(systemName: "photo")
                            .font(.largeTitle)
                            .foregroundColor(.gray)
                        Text("No photo")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .cornerRadius(12, corners: [.topLeft, .topRight])
        }
    }
}

// MARK: - Compact Variant

/// A compact version of the listing card for list views
struct CompactListingCard: View {
    let listing: ProduceListing
    let showVerificationBadge: Bool
    let onTap: (() -> Void)?
    
    init(
        listing: ProduceListing,
        showVerificationBadge: Bool = true,
        onTap: (() -> Void)? = nil
    ) {
        self.listing = listing
        self.showVerificationBadge = showVerificationBadge
        self.onTap = onTap
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Thumbnail
            thumbnailSection
            
            // Content
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(listing.produceType)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if showVerificationBadge {
                        VerificationBadge(status: listing.status, size: .tiny)
                    }
                }
                
                Text("KES \(listing.pricePerKg, specifier: "%.2f")/kg")
                    .font(.subheadline)
                    .foregroundColor(.green)
                
                Text("\(listing.quantity, specifier: "%.0f") kg • Ready: \(listing.readinessDate, style: .date)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(8)
        .background(Color(.systemBackground))
        .cornerRadius(8)
        .onTapGesture {
            onTap?()
        }
    }
    
    @ViewBuilder
    private var thumbnailSection: some View {
        if let firstPhotoUrl = listing.photoUrls.first {
            CachedAsyncImage(url: firstPhotoUrl) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 60, height: 60)
                    .clipped()
            } placeholder: {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 60, height: 60)
                    .overlay {
                        ProgressView()
                            .scaleEffect(0.7)
                    }
            }
            .cornerRadius(8)
        } else {
            Rectangle()
                .fill(Color.gray.opacity(0.2))
                .frame(width: 60, height: 60)
                .overlay {
                    Image(systemName: "photo")
                        .foregroundColor(.gray)
                }
                .cornerRadius(8)
        }
    }
}

// MARK: - Helper Extension

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

// MARK: - Previews

#Preview("Listing Card") {
    let sampleListing = ProduceListing(
        id: UUID(),
        farmerId: UUID(),
        produceType: "Tomatoes",
        quantity: 500,
        pricePerKg: 85.50,
        description: "Fresh organic tomatoes from our farm",
        harvestDate: Date(),
        expiryDate: Date().addingTimeInterval(86400 * 7),
        readinessDate: Date().addingTimeInterval(86400 * 3),
        location: GPSCoordinate(latitude: -1.2921, longitude: 36.8219),
        photoUrls: [],
        status: .verified,
        createdAt: Date(),
        updatedAt: Date(),
        verifiedBy: nil,
        verifiedAt: nil,
        rejectionReason: nil
    )
    
    ScrollView {
        VStack(spacing: 16) {
            ListingCard(listing: sampleListing)
            
            ListingCard(
                listing: ProduceListing(
                    id: UUID(),
                    farmerId: UUID(),
                    produceType: "Cabbage",
                    quantity: 300,
                    pricePerKg: 45.00,
                    description: "Fresh cabbage ready for harvest",
                    harvestDate: Date(),
                    expiryDate: Date().addingTimeInterval(86400 * 14),
                    readinessDate: Date().addingTimeInterval(86400 * 7),
                    location: GPSCoordinate(latitude: -1.2921, longitude: 36.8219),
                    photoUrls: [],
                    status: .pending,
                    createdAt: Date(),
                    updatedAt: Date(),
                    verifiedBy: nil,
                    verifiedAt: nil,
                    rejectionReason: nil
                )
            )
        }
        .padding()
    }
}

#Preview("Compact Listing Card") {
    let sampleListing = ProduceListing(
        id: UUID(),
        farmerId: UUID(),
        produceType: "Tomatoes",
        quantity: 500,
        pricePerKg: 85.50,
        description: "Fresh organic tomatoes from our farm",
        harvestDate: Date(),
        expiryDate: Date().addingTimeInterval(86400 * 7),
        readinessDate: Date().addingTimeInterval(86400 * 3),
        location: GPSCoordinate(latitude: -1.2921, longitude: 36.8219),
        photoUrls: [],
        status: .verified,
        createdAt: Date(),
        updatedAt: Date(),
        verifiedBy: nil,
        verifiedAt: nil,
        rejectionReason: nil
    )
    
    List {
        CompactListingCard(listing: sampleListing)
        CompactListingCard(
            listing: ProduceListing(
                id: UUID(),
                farmerId: UUID(),
                produceType: "Cabbage",
                quantity: 300,
                pricePerKg: 45.00,
                description: "Fresh cabbage ready for harvest",
                harvestDate: Date(),
                expiryDate: Date().addingTimeInterval(86400 * 14),
                readinessDate: Date().addingTimeInterval(86400 * 7),
                location: GPSCoordinate(latitude: -1.2921, longitude: 36.8219),
                photoUrls: [],
                status: .pending,
                createdAt: Date(),
                updatedAt: Date(),
                verifiedBy: nil,
                verifiedAt: nil,
                rejectionReason: nil
            )
        )
    }
}
