//
//  ErrorView.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI

/// A reusable error view component for displaying error states
struct ErrorView: View {
    let title: String
    let message: String
    let icon: String
    let retryAction: (() -> Void)?
    
    init(
        title: String = "Something went wrong",
        message: String,
        icon: String = "exclamationmark.triangle.fill",
        retryAction: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.icon = icon
        self.retryAction = retryAction
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(.red)
            
            VStack(spacing: 8) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                
                Text(message)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            if let retryAction = retryAction {
                Button(action: retryAction) {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.clockwise")
                        Text("Try Again")
                    }
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.blue)
                    .cornerRadius(10)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Inline Error View

/// A compact inline error view for forms and lists
struct InlineErrorView: View {
    let message: String
    let dismissAction: (() -> Void)?
    
    init(message: String, dismissAction: (() -> Void)? = nil) {
        self.message = message
        self.dismissAction = dismissAction
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundColor(.red)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
            
            Spacer()
            
            if let dismissAction = dismissAction {
                Button(action: dismissAction) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(12)
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
}

// MARK: - Network Error View

/// A specialized error view for network connectivity issues
struct NetworkErrorView: View {
    let retryAction: (() -> Void)?
    
    init(retryAction: (() -> Void)? = nil) {
        self.retryAction = retryAction
    }
    
    var body: some View {
        ErrorView(
            title: "No Internet Connection",
            message: "Please check your network connection and try again.",
            icon: "wifi.slash",
            retryAction: retryAction
        )
    }
}

// MARK: - Empty State View

/// A view for displaying empty states (no data)
struct EmptyStateView: View {
    let title: String
    let message: String
    let icon: String
    let actionTitle: String?
    let action: (() -> Void)?
    
    init(
        title: String,
        message: String,
        icon: String = "tray.fill",
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.icon = icon
        self.actionTitle = actionTitle
        self.action = action
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            VStack(spacing: 8) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                
                Text(message)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                        Text(actionTitle)
                    }
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.blue)
                    .cornerRadius(10)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Alert Banner

/// A dismissible alert banner for temporary error messages
struct AlertBanner: View {
    let message: String
    let type: AlertType
    let dismissAction: () -> Void
    
    init(message: String, type: AlertType = .error, dismissAction: @escaping () -> Void) {
        self.message = message
        self.type = type
        self.dismissAction = dismissAction
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: type.icon)
                .foregroundColor(type.color)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
            
            Spacer()
            
            Button(action: dismissAction) {
                Image(systemName: "xmark")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(type.backgroundColor)
        .cornerRadius(10)
        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

// MARK: - Alert Type

enum AlertType {
    case error
    case warning
    case success
    case info
    
    var icon: String {
        switch self {
        case .error:
            return "exclamationmark.circle.fill"
        case .warning:
            return "exclamationmark.triangle.fill"
        case .success:
            return "checkmark.circle.fill"
        case .info:
            return "info.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .error:
            return .red
        case .warning:
            return .orange
        case .success:
            return .green
        case .info:
            return .blue
        }
    }
    
    var backgroundColor: Color {
        switch self {
        case .error:
            return Color.red.opacity(0.1)
        case .warning:
            return Color.orange.opacity(0.1)
        case .success:
            return Color.green.opacity(0.1)
        case .info:
            return Color.blue.opacity(0.1)
        }
    }
}

// MARK: - Field Error View

/// A small error message for form field validation
struct FieldErrorView: View {
    let message: String
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.caption)
            Text(message)
                .font(.caption)
        }
        .foregroundColor(.red)
        .padding(.top, 4)
    }
}

// MARK: - Previews

#Preview("Error View") {
    ErrorView(
        title: "Failed to Load Data",
        message: "We couldn't load your listings. Please check your internet connection and try again.",
        retryAction: {
            print("Retry tapped")
        }
    )
}

#Preview("Network Error View") {
    NetworkErrorView {
        print("Retry network")
    }
}

#Preview("Inline Error View") {
    VStack(spacing: 16) {
        InlineErrorView(
            message: "Invalid phone number format. Please use the format: +254XXXXXXXXX"
        )
        
        InlineErrorView(
            message: "Failed to upload photo. Please try again.",
            dismissAction: {
                print("Dismiss")
            }
        )
    }
    .padding()
}

#Preview("Empty State View") {
    EmptyStateView(
        title: "No Listings Yet",
        message: "You haven't created any produce listings. Start by adding your first listing to connect with retailers.",
        icon: "leaf.fill",
        actionTitle: "Create Listing",
        action: {
            print("Create listing")
        }
    )
}

#Preview("Alert Banners") {
    VStack(spacing: 16) {
        AlertBanner(
            message: "Failed to save changes. Please try again.",
            type: .error,
            dismissAction: { print("Dismiss error") }
        )
        
        AlertBanner(
            message: "Your listing is pending verification.",
            type: .warning,
            dismissAction: { print("Dismiss warning") }
        )
        
        AlertBanner(
            message: "Listing created successfully!",
            type: .success,
            dismissAction: { print("Dismiss success") }
        )
        
        AlertBanner(
            message: "New demand ads are available.",
            type: .info,
            dismissAction: { print("Dismiss info") }
        )
    }
    .padding()
}

#Preview("Field Error View") {
    VStack(alignment: .leading, spacing: 8) {
        TextField("Phone Number", text: .constant("+254"))
            .textFieldStyle(RoundedBorderTextFieldStyle())
        
        FieldErrorView(message: "Phone number must be at least 10 digits")
    }
    .padding()
}
