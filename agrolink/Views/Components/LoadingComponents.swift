//
//  LoadingComponents.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI

// MARK: - Skeleton Loading Views

/// A skeleton placeholder for list items
struct SkeletonListItem: View {
    @State private var isAnimating = false
    
    var body: some View {
        HStack(spacing: 12) {
            // Image placeholder
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.3))
                .frame(width: 60, height: 60)
                .shimmer(isAnimating: isAnimating)
            
            VStack(alignment: .leading, spacing: 8) {
                // Title placeholder
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 16)
                    .frame(maxWidth: .infinity)
                    .shimmer(isAnimating: isAnimating)
                
                // Subtitle placeholder
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 12)
                    .frame(maxWidth: 200)
                    .shimmer(isAnimating: isAnimating)
                
                // Detail placeholder
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 12)
                    .frame(maxWidth: 150)
                    .shimmer(isAnimating: isAnimating)
            }
        }
        .padding(.vertical, 8)
        .onAppear {
            isAnimating = true
        }
    }
}

/// A skeleton placeholder for listing cards
struct SkeletonListingCard: View {
    @State private var isAnimating = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Image placeholder
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.gray.opacity(0.3))
                .frame(height: 200)
                .shimmer(isAnimating: isAnimating)
            
            VStack(alignment: .leading, spacing: 8) {
                // Title placeholder
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 20)
                    .frame(maxWidth: 200)
                    .shimmer(isAnimating: isAnimating)
                
                // Price placeholder
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 16)
                    .frame(maxWidth: 120)
                    .shimmer(isAnimating: isAnimating)
                
                // Details placeholder
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 14)
                    .frame(maxWidth: 150)
                    .shimmer(isAnimating: isAnimating)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
        .onAppear {
            isAnimating = true
        }
    }
}

/// A skeleton placeholder for dashboard cards
struct SkeletonDashboardCard: View {
    @State private var isAnimating = false
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon placeholder
            Circle()
                .fill(Color.gray.opacity(0.3))
                .frame(width: 60, height: 60)
                .shimmer(isAnimating: isAnimating)
            
            VStack(alignment: .leading, spacing: 8) {
                // Title placeholder
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 14)
                    .frame(maxWidth: 120)
                    .shimmer(isAnimating: isAnimating)
                
                // Value placeholder
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 24)
                    .frame(maxWidth: 150)
                    .shimmer(isAnimating: isAnimating)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
        .onAppear {
            isAnimating = true
        }
    }
}

// MARK: - Progress Indicators

/// A circular progress indicator with percentage
struct CircularProgressView: View {
    let progress: Double // 0.0 to 1.0
    let lineWidth: CGFloat = 8
    
    var body: some View {
        ZStack {
            // Background circle
            Circle()
                .stroke(Color.gray.opacity(0.3), lineWidth: lineWidth)
            
            // Progress circle
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    Color.blue,
                    style: StrokeStyle(
                        lineWidth: lineWidth,
                        lineCap: .round
                    )
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut, value: progress)
            
            // Percentage text
            Text("\(Int(progress * 100))%")
                .font(.caption)
                .fontWeight(.semibold)
        }
    }
}

/// A linear progress bar
struct LinearProgressView: View {
    let progress: Double // 0.0 to 1.0
    let height: CGFloat = 8
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Background
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: height)
                
                // Progress
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(Color.blue)
                    .frame(width: geometry.size.width * progress, height: height)
                    .animation(.easeInOut, value: progress)
            }
        }
        .frame(height: height)
    }
}

/// Upload progress indicator with file info
struct UploadProgressView: View {
    let fileName: String
    let progress: Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "arrow.up.circle.fill")
                    .foregroundColor(.blue)
                Text(fileName)
                    .font(.subheadline)
                    .lineLimit(1)
                Spacer()
                Text("\(Int(progress * 100))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            LinearProgressView(progress: progress)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(10)
        .shadow(color: Color.black.opacity(0.1), radius: 3, x: 0, y: 2)
    }
}

// MARK: - Loading Overlay

/// A full-screen loading overlay
struct LoadingOverlay: View {
    let message: String?
    
    init(message: String? = nil) {
        self.message = message
    }
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                    .tint(.white)
                
                if let message = message {
                    Text(message)
                        .font(.subheadline)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
            }
            .padding(24)
            .background(Color(.systemBackground))
            .cornerRadius(16)
            .shadow(radius: 10)
        }
    }
}

// MARK: - Shimmer Effect

extension View {
    func shimmer(isAnimating: Bool) -> some View {
        self.modifier(ShimmerModifier(isAnimating: isAnimating))
    }
}

struct ShimmerModifier: ViewModifier {
    let isAnimating: Bool
    @State private var phase: CGFloat = 0
    
    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geometry in
                    if isAnimating {
                        LinearGradient(
                            gradient: Gradient(colors: [
                                .clear,
                                .white.opacity(0.3),
                                .clear
                            ]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: geometry.size.width * 2)
                        .offset(x: -geometry.size.width + (geometry.size.width * 2 * phase))
                        .mask(content)
                    }
                }
            )
            .onAppear {
                if isAnimating {
                    withAnimation(
                        .linear(duration: 1.5)
                        .repeatForever(autoreverses: false)
                    ) {
                        phase = 1
                    }
                }
            }
    }
}

// MARK: - Previews

#Preview("Skeleton List Item") {
    List {
        ForEach(0..<5, id: \.self) { _ in
            SkeletonListItem()
        }
    }
}

#Preview("Skeleton Listing Card") {
    ScrollView {
        VStack(spacing: 16) {
            ForEach(0..<3, id: \.self) { _ in
                SkeletonListingCard()
                    .padding(.horizontal)
            }
        }
        .padding(.vertical)
    }
}

#Preview("Skeleton Dashboard Card") {
    VStack(spacing: 16) {
        ForEach(0..<3, id: \.self) { _ in
            SkeletonDashboardCard()
        }
    }
    .padding()
}

#Preview("Progress Indicators") {
    VStack(spacing: 32) {
        CircularProgressView(progress: 0.65)
            .frame(width: 80, height: 80)
        
        LinearProgressView(progress: 0.45)
            .frame(height: 8)
            .padding(.horizontal)
        
        UploadProgressView(fileName: "photo_001.jpg", progress: 0.75)
            .padding()
    }
}

#Preview("Loading Overlay") {
    ZStack {
        Color.gray.opacity(0.2)
        LoadingOverlay(message: "Uploading photos...")
    }
}

// MARK: - Image Thumbnail

/// A thumbnail view for selected images with remove button
struct ImageThumbnail: View {
    let image: UIImage
    let onRemove: () -> Void
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 100, height: 100)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.white)
                    .background(
                        Circle()
                            .fill(Color.black.opacity(0.6))
                            .frame(width: 24, height: 24)
                    )
            }
            .padding(4)
        }
    }
}

#Preview("Image Thumbnail") {
    ImageThumbnail(image: UIImage(systemName: "photo")!) {
        print("Remove tapped")
    }
}
