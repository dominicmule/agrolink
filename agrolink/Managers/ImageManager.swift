//
//  ImageManager.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import UIKit
import SwiftUI
import PhotosUI
import ComposableArchitecture

class ImageManager {
    static let shared = ImageManager()
    
    private init() {}
    
    // MARK: - Image Compression
    
    /// Compresses an image to a target size in kilobytes
    /// - Parameters:
    ///   - image: The UIImage to compress
    ///   - maxSizeKB: Maximum size in kilobytes (default: 500KB)
    /// - Returns: Compressed image data, or nil if compression fails
    func compressImage(_ image: UIImage, maxSizeKB: Int = 500) -> Data? {
        let maxBytes = maxSizeKB * 1024
        var compression: CGFloat = 1.0
        var imageData = image.jpegData(compressionQuality: compression)
        
        // Reduce quality until size is acceptable
        while let data = imageData, data.count > maxBytes && compression > 0.1 {
            compression -= 0.1
            imageData = image.jpegData(compressionQuality: compression)
        }
        
        return imageData
    }
    
    // MARK: - Image Resize
    
    /// Resizes an image while maintaining aspect ratio
    /// - Parameters:
    ///   - image: The UIImage to resize
    ///   - maxDimension: Maximum width or height in pixels (default: 1024)
    /// - Returns: Resized UIImage
    func resizeImage(_ image: UIImage, maxDimension: CGFloat = 1024) -> UIImage {
        let size = image.size
        
        // Check if resize is needed
        guard size.width > maxDimension || size.height > maxDimension else {
            return image
        }
        
        // Calculate new size maintaining aspect ratio
        let aspectRatio = size.width / size.height
        let newSize: CGSize
        
        if size.width > size.height {
            newSize = CGSize(width: maxDimension, height: maxDimension / aspectRatio)
        } else {
            newSize = CGSize(width: maxDimension * aspectRatio, height: maxDimension)
        }
        
        // Render resized image
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resizedImage = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
        
        return resizedImage
    }
    
    // MARK: - Combined Processing
    
    /// Resizes and compresses an image for upload
    /// - Parameters:
    ///   - image: The UIImage to process
    ///   - maxDimension: Maximum width or height in pixels
    ///   - maxSizeKB: Maximum size in kilobytes
    /// - Returns: Processed image data, or nil if processing fails
    func processImageForUpload(_ image: UIImage, maxDimension: CGFloat = 1024, maxSizeKB: Int = 500) -> Data? {
        let resizedImage = resizeImage(image, maxDimension: maxDimension)
        return compressImage(resizedImage, maxSizeKB: maxSizeKB)
    }
    
    // MARK: - Photo Upload
    
    /// Uploads multiple photos from PhotosPickerItems
    /// - Parameters:
    ///   - items: Array of PhotosPickerItem to upload
    ///   - listingId: ID of the listing these photos belong to
    /// - Returns: Array of uploaded photo URLs
    func uploadPhotos(_ items: [PhotosPickerItem], listingId: UUID) async throws -> [String] {
        var uploadedUrls: [String] = []
        
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data),
               let processedData = processImageForUpload(image) {
                
                let url = try await SupabaseManager.shared.uploadPhoto(
                    data: processedData,
                    listingId: listingId
                )
                uploadedUrls.append(url)
            }
        }
        
        return uploadedUrls
    }
}

// MARK: - Dependency
// Note: ImageManager dependency is registered in Dependencies.swift
