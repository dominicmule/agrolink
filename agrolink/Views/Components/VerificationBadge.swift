//
//  VerificationBadge.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI

/// A reusable badge component for displaying verification status
struct VerificationBadge: View {
    let status: VerificationStatus
    let size: BadgeSize
    
    init(status: VerificationStatus, size: BadgeSize = .medium) {
        self.status = status
        self.size = size
    }
    
    var body: some View {
        HStack(spacing: size.spacing) {
            Image(systemName: iconName)
                .font(size.iconFont)
            
            if size != .tiny {
                Text(statusText)
                    .font(size.textFont)
                    .fontWeight(.medium)
            }
        }
        .padding(.horizontal, size.horizontalPadding)
        .padding(.vertical, size.verticalPadding)
        .background(backgroundColor)
        .foregroundColor(foregroundColor)
        .cornerRadius(size.cornerRadius)
    }
    
    // MARK: - Computed Properties
    
    private var iconName: String {
        switch status {
        case .verified:
            return "checkmark.seal.fill"
        case .pending:
            return "clock.fill"
        case .rejected:
            return "xmark.seal.fill"
        }
    }
    
    private var statusText: String {
        switch status {
        case .verified:
            return "Verified"
        case .pending:
            return "Pending"
        case .rejected:
            return "Rejected"
        }
    }
    
    private var backgroundColor: Color {
        switch status {
        case .verified:
            return Color.green.opacity(0.15)
        case .pending:
            return Color.orange.opacity(0.15)
        case .rejected:
            return Color.red.opacity(0.15)
        }
    }
    
    private var foregroundColor: Color {
        switch status {
        case .verified:
            return Color.green
        case .pending:
            return Color.orange
        case .rejected:
            return Color.red
        }
    }
}

// MARK: - Badge Size

enum BadgeSize {
    case tiny
    case small
    case medium
    case large
    
    var iconFont: Font {
        switch self {
        case .tiny:
            return .system(size: 10)
        case .small:
            return .caption
        case .medium:
            return .subheadline
        case .large:
            return .body
        }
    }
    
    var textFont: Font {
        switch self {
        case .tiny:
            return .system(size: 8)
        case .small:
            return .caption2
        case .medium:
            return .caption
        case .large:
            return .subheadline
        }
    }
    
    var horizontalPadding: CGFloat {
        switch self {
        case .tiny:
            return 4
        case .small:
            return 6
        case .medium:
            return 8
        case .large:
            return 12
        }
    }
    
    var verticalPadding: CGFloat {
        switch self {
        case .tiny:
            return 2
        case .small:
            return 3
        case .medium:
            return 4
        case .large:
            return 6
        }
    }
    
    var cornerRadius: CGFloat {
        switch self {
        case .tiny:
            return 4
        case .small:
            return 6
        case .medium:
            return 8
        case .large:
            return 10
        }
    }
    
    var spacing: CGFloat {
        switch self {
        case .tiny:
            return 0
        case .small:
            return 3
        case .medium:
            return 4
        case .large:
            return 6
        }
    }
}

// MARK: - Icon-Only Variant

/// A simple icon-only verification badge
struct VerificationIcon: View {
    let status: VerificationStatus
    let size: CGFloat
    
    init(status: VerificationStatus, size: CGFloat = 20) {
        self.status = status
        self.size = size
    }
    
    var body: some View {
        Image(systemName: iconName)
            .font(.system(size: size))
            .foregroundColor(color)
    }
    
    private var iconName: String {
        switch status {
        case .verified:
            return "checkmark.seal.fill"
        case .pending:
            return "clock.fill"
        case .rejected:
            return "xmark.seal.fill"
        }
    }
    
    private var color: Color {
        switch status {
        case .verified:
            return .green
        case .pending:
            return .orange
        case .rejected:
            return .red
        }
    }
}

// MARK: - Status Row Variant

/// A full-width status row with verification badge
struct VerificationStatusRow: View {
    let status: VerificationStatus
    let notes: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Verification Status")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                VerificationBadge(status: status, size: .medium)
            }
            
            if let notes = notes, !notes.isEmpty, status == .rejected {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Rejection Notes:")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                    
                    Text(notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(6)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(10)
    }
}

// MARK: - Previews

#Preview("Verification Badges - All Sizes") {
    VStack(spacing: 20) {
        Text("Verified Status")
            .font(.headline)
        
        HStack(spacing: 12) {
            VerificationBadge(status: .verified, size: .tiny)
            VerificationBadge(status: .verified, size: .small)
            VerificationBadge(status: .verified, size: .medium)
            VerificationBadge(status: .verified, size: .large)
        }
        
        Divider()
        
        Text("Pending Status")
            .font(.headline)
        
        HStack(spacing: 12) {
            VerificationBadge(status: .pending, size: .tiny)
            VerificationBadge(status: .pending, size: .small)
            VerificationBadge(status: .pending, size: .medium)
            VerificationBadge(status: .pending, size: .large)
        }
        
        Divider()
        
        Text("Rejected Status")
            .font(.headline)
        
        HStack(spacing: 12) {
            VerificationBadge(status: .rejected, size: .tiny)
            VerificationBadge(status: .rejected, size: .small)
            VerificationBadge(status: .rejected, size: .medium)
            VerificationBadge(status: .rejected, size: .large)
        }
    }
    .padding()
}

#Preview("Verification Icons") {
    HStack(spacing: 20) {
        VerificationIcon(status: .verified, size: 24)
        VerificationIcon(status: .pending, size: 24)
        VerificationIcon(status: .rejected, size: 24)
    }
    .padding()
}

#Preview("Verification Status Row") {
    VStack(spacing: 16) {
        VerificationStatusRow(status: .verified, notes: nil)
        
        VerificationStatusRow(status: .pending, notes: nil)
        
        VerificationStatusRow(
            status: .rejected,
            notes: "The produce quality does not meet our standards. Please ensure proper handling and storage."
        )
    }
    .padding()
}
