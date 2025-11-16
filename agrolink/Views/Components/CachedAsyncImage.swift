//
//  CachedAsyncImage.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI

/// A view that loads and displays an image from a URL with caching support
struct CachedAsyncImage<Content: View, Placeholder: View>: View {
    let url: String
    let content: (Image) -> Content
    let placeholder: () -> Placeholder
    
    @State private var image: UIImage?
    @State private var isLoading = false
    
    init(
        url: String,
        @ViewBuilder content: @escaping (Image) -> Content,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        self.url = url
        self.content = content
        self.placeholder = placeholder
    }
    
    var body: some View {
        Group {
            if let image = image {
                content(Image(uiImage: image))
            } else {
                placeholder()
                    .task {
                        await loadImage()
                    }
            }
        }
    }
    
    private func loadImage() async {
        guard !isLoading else { return }
        isLoading = true
        
        if let cachedImage = await ImageCache.shared.image(for: url) {
            self.image = cachedImage
        }
        
        isLoading = false
    }
}

// MARK: - Convenience Initializers

extension CachedAsyncImage where Content == Image, Placeholder == ProgressView<EmptyView, EmptyView> {
    /// Creates a cached async image with default placeholder
    init(url: String) {
        self.init(
            url: url,
            content: { $0.resizable() },
            placeholder: { ProgressView() }
        )
    }
}

extension CachedAsyncImage where Placeholder == ProgressView<EmptyView, EmptyView> {
    /// Creates a cached async image with custom content and default placeholder
    init(url: String, @ViewBuilder content: @escaping (Image) -> Content) {
        self.init(
            url: url,
            content: content,
            placeholder: { ProgressView() }
        )
    }
}

// MARK: - Preview

#Preview {
    CachedAsyncImage(url: "https://example.com/image.jpg") { image in
        image
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(width: 200, height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 12))
    } placeholder: {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color.gray.opacity(0.3))
            .frame(width: 200, height: 200)
            .overlay {
                ProgressView()
            }
    }
}

