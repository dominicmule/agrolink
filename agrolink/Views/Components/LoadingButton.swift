//
//  LoadingButton.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI

/// A reusable button component with loading state support
struct LoadingButton: View {
    let title: String
    let isLoading: Bool
    let isDisabled: Bool
    let style: ButtonStyle
    let action: () -> Void
    
    init(
        title: String,
        isLoading: Bool = false,
        isDisabled: Bool = false,
        style: ButtonStyle = .primary,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.isLoading = isLoading
        self.isDisabled = isDisabled
        self.style = style
        self.action = action
    }
    
    var body: some View {
        Button(action: {
            if !isLoading && !isDisabled {
                action()
            }
        }) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: style.foregroundColor))
                        .scaleEffect(0.9)
                }
                
                Text(isLoading ? "Loading..." : title)
                    .font(.body)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(backgroundColor)
            .foregroundColor(style.foregroundColor)
            .cornerRadius(10)
            .opacity(isDisabled || isLoading ? 0.6 : 1.0)
        }
        .disabled(isDisabled || isLoading)
    }
    
    private var backgroundColor: Color {
        if isDisabled || isLoading {
            return style.backgroundColor.opacity(0.5)
        }
        return style.backgroundColor
    }
}

// MARK: - Button Styles

extension LoadingButton {
    enum ButtonStyle {
        case primary
        case secondary
        case destructive
        case success
        case outline
        
        var backgroundColor: Color {
            switch self {
            case .primary:
                return .blue
            case .secondary:
                return Color(.systemGray5)
            case .destructive:
                return .red
            case .success:
                return .green
            case .outline:
                return .clear
            }
        }
        
        var foregroundColor: Color {
            switch self {
            case .primary, .destructive, .success:
                return .white
            case .secondary:
                return .primary
            case .outline:
                return .blue
            }
        }
    }
}

// MARK: - Icon Button Variant

/// A loading button with an icon
struct IconLoadingButton: View {
    let title: String
    let icon: String
    let isLoading: Bool
    let isDisabled: Bool
    let style: LoadingButton.ButtonStyle
    let action: () -> Void
    
    init(
        title: String,
        icon: String,
        isLoading: Bool = false,
        isDisabled: Bool = false,
        style: LoadingButton.ButtonStyle = .primary,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isLoading = isLoading
        self.isDisabled = isDisabled
        self.style = style
        self.action = action
    }
    
    var body: some View {
        Button(action: {
            if !isLoading && !isDisabled {
                action()
            }
        }) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: style.foregroundColor))
                        .scaleEffect(0.9)
                } else {
                    Image(systemName: icon)
                        .font(.body)
                }
                
                Text(title)
                    .font(.body)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(backgroundColor)
            .foregroundColor(style.foregroundColor)
            .cornerRadius(10)
            .opacity(isDisabled || isLoading ? 0.6 : 1.0)
        }
        .disabled(isDisabled || isLoading)
    }
    
    private var backgroundColor: Color {
        if isDisabled || isLoading {
            return style.backgroundColor.opacity(0.5)
        }
        return style.backgroundColor
    }
}

// MARK: - Compact Button Variant

/// A compact loading button for inline actions
struct CompactLoadingButton: View {
    let title: String
    let isLoading: Bool
    let isDisabled: Bool
    let style: LoadingButton.ButtonStyle
    let action: () -> Void
    
    init(
        title: String,
        isLoading: Bool = false,
        isDisabled: Bool = false,
        style: LoadingButton.ButtonStyle = .primary,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.isLoading = isLoading
        self.isDisabled = isDisabled
        self.style = style
        self.action = action
    }
    
    var body: some View {
        Button(action: {
            if !isLoading && !isDisabled {
                action()
            }
        }) {
            HStack(spacing: 6) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: style.foregroundColor))
                        .scaleEffect(0.7)
                }
                
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(backgroundColor)
            .foregroundColor(style.foregroundColor)
            .cornerRadius(8)
            .opacity(isDisabled || isLoading ? 0.6 : 1.0)
        }
        .disabled(isDisabled || isLoading)
    }
    
    private var backgroundColor: Color {
        if isDisabled || isLoading {
            return style.backgroundColor.opacity(0.5)
        }
        return style.backgroundColor
    }
}

// MARK: - Floating Action Button

/// A circular floating action button with loading state
struct FloatingActionButton: View {
    let icon: String
    let isLoading: Bool
    let backgroundColor: Color
    let foregroundColor: Color
    let action: () -> Void
    
    init(
        icon: String,
        isLoading: Bool = false,
        backgroundColor: Color = .blue,
        foregroundColor: Color = .white,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.isLoading = isLoading
        self.backgroundColor = backgroundColor
        self.foregroundColor = foregroundColor
        self.action = action
    }
    
    var body: some View {
        Button(action: {
            if !isLoading {
                action()
            }
        }) {
            ZStack {
                Circle()
                    .fill(backgroundColor)
                    .frame(width: 56, height: 56)
                    .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: foregroundColor))
                } else {
                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundColor(foregroundColor)
                }
            }
        }
        .disabled(isLoading)
    }
}

// MARK: - Previews

#Preview("Loading Buttons - All Styles") {
    VStack(spacing: 16) {
        LoadingButton(title: "Primary Button", style: .primary) {
            print("Primary tapped")
        }
        
        LoadingButton(title: "Loading...", isLoading: true, style: .primary) {
            print("Loading")
        }
        
        LoadingButton(title: "Disabled Button", isDisabled: true, style: .primary) {
            print("Disabled")
        }
        
        LoadingButton(title: "Secondary Button", style: .secondary) {
            print("Secondary tapped")
        }
        
        LoadingButton(title: "Delete", style: .destructive) {
            print("Delete tapped")
        }
        
        LoadingButton(title: "Success", style: .success) {
            print("Success tapped")
        }
        
        LoadingButton(title: "Outline", style: .outline) {
            print("Outline tapped")
        }
    }
    .padding()
}

#Preview("Icon Loading Buttons") {
    VStack(spacing: 16) {
        IconLoadingButton(
            title: "Sign In",
            icon: "arrow.right.circle.fill",
            style: .primary
        ) {
            print("Sign in tapped")
        }
        
        IconLoadingButton(
            title: "Uploading...",
            icon: "arrow.up.circle.fill",
            isLoading: true,
            style: .primary
        ) {
            print("Upload")
        }
        
        IconLoadingButton(
            title: "Save Profile",
            icon: "checkmark.circle.fill",
            style: .success
        ) {
            print("Save tapped")
        }
        
        IconLoadingButton(
            title: "Delete Listing",
            icon: "trash.fill",
            style: .destructive
        ) {
            print("Delete tapped")
        }
    }
    .padding()
}

#Preview("Compact Loading Buttons") {
    VStack(spacing: 12) {
        HStack {
            CompactLoadingButton(title: "Cancel", style: .secondary) {
                print("Cancel")
            }
            
            CompactLoadingButton(title: "Confirm", style: .primary) {
                print("Confirm")
            }
        }
        
        HStack {
            CompactLoadingButton(title: "Processing...", isLoading: true, style: .primary) {
                print("Processing")
            }
        }
    }
    .padding()
}

#Preview("Floating Action Button") {
    ZStack {
        Color.gray.opacity(0.1)
            .ignoresSafeArea()
        
        VStack {
            Spacer()
            HStack {
                Spacer()
                VStack(spacing: 20) {
                    FloatingActionButton(icon: "plus") {
                        print("Add tapped")
                    }
                    
                    FloatingActionButton(
                        icon: "plus",
                        isLoading: true
                    ) {
                        print("Loading")
                    }
                    
                    FloatingActionButton(
                        icon: "camera.fill",
                        backgroundColor: .green
                    ) {
                        print("Camera tapped")
                    }
                }
                .padding()
            }
        }
    }
}
