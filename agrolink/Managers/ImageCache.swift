//
//  ImageCache.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import UIKit

/// Image cache manager using NSCache for efficient memory management
class ImageCache {
    static let shared = ImageCache()
    
    private let cache = NSCache<NSString, UIImage>()
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    
    private init() {
        // Configure NSCache
        cache.countLimit = 100 // Maximum 100 images in memory
        cache.totalCostLimit = 50 * 1024 * 1024 // 50MB memory limit
        
        // Set up disk cache directory
        let cachesDirectory = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        cacheDirectory = cachesDirectory.appendingPathComponent("ImageCache")
        
        // Create cache directory if it doesn't exist
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        
        // Set up cache eviction on memory warning
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(clearMemoryCache),
            name: UIApplication.didReceiveMemoryWarningNotification,
            object: nil
        )
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Public Methods
    
    /// Retrieves an image from cache or downloads it
    /// - Parameter url: URL string of the image
    /// - Returns: Cached or downloaded UIImage, or nil if unavailable
    func image(for url: String) async -> UIImage? {
        let key = NSString(string: url)
        
        // Check memory cache first
        if let cachedImage = cache.object(forKey: key) {
            print("✅ [ImageCache] Memory cache hit for: \(url)")
            return cachedImage
        }
        
        // Check disk cache
        if let diskImage = loadFromDisk(url: url) {
            print("✅ [ImageCache] Disk cache hit for: \(url)")
            // Store in memory cache for faster access
            cache.setObject(diskImage, forKey: key)
            return diskImage
        }
        
        // Download image
        print("🔍 [ImageCache] Downloading image: \(url)")
        guard let downloadedImage = await downloadImage(from: url) else {
            print("❌ [ImageCache] Failed to download: \(url)")
            return nil
        }
        
        // Cache the downloaded image
        cacheImage(downloadedImage, for: url)
        
        return downloadedImage
    }
    
    /// Caches an image in both memory and disk
    /// - Parameters:
    ///   - image: UIImage to cache
    ///   - url: URL string to use as cache key
    func cacheImage(_ image: UIImage, for url: String) {
        let key = NSString(string: url)
        
        // Store in memory cache
        cache.setObject(image, forKey: key)
        
        // Store in disk cache
        saveToDisk(image: image, url: url)
        
        print("✅ [ImageCache] Cached image: \(url)")
    }
    
    /// Removes an image from cache
    /// - Parameter url: URL string of the image to remove
    func removeImage(for url: String) {
        let key = NSString(string: url)
        
        // Remove from memory cache
        cache.removeObject(forKey: key)
        
        // Remove from disk cache
        let filePath = diskCachePath(for: url)
        try? fileManager.removeItem(at: filePath)
        
        print("🗑️ [ImageCache] Removed image: \(url)")
    }
    
    /// Clears all cached images from memory
    @objc func clearMemoryCache() {
        cache.removeAllObjects()
        print("🧹 [ImageCache] Cleared memory cache")
    }
    
    /// Clears all cached images from disk
    func clearDiskCache() {
        try? fileManager.removeItem(at: cacheDirectory)
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        print("🧹 [ImageCache] Cleared disk cache")
    }
    
    /// Clears all cached images from both memory and disk
    func clearAllCache() {
        clearMemoryCache()
        clearDiskCache()
    }
    
    // MARK: - Private Methods
    
    private func downloadImage(from urlString: String) async -> UIImage? {
        guard let url = URL(string: urlString) else { return nil }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            return UIImage(data: data)
        } catch {
            print("❌ [ImageCache] Download error: \(error.localizedDescription)")
            return nil
        }
    }
    
    private func diskCachePath(for url: String) -> URL {
        // Create a safe filename from the URL
        let filename = url.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? UUID().uuidString
        return cacheDirectory.appendingPathComponent(filename)
    }
    
    private func saveToDisk(image: UIImage, url: String) {
        guard let data = image.jpegData(compressionQuality: 0.8) else { return }
        let filePath = diskCachePath(for: url)
        
        do {
            try data.write(to: filePath)
        } catch {
            print("❌ [ImageCache] Failed to save to disk: \(error.localizedDescription)")
        }
    }
    
    private func loadFromDisk(url: String) -> UIImage? {
        let filePath = diskCachePath(for: url)
        
        guard fileManager.fileExists(atPath: filePath.path),
              let data = try? Data(contentsOf: filePath),
              let image = UIImage(data: data) else {
            return nil
        }
        
        return image
    }
    
    // MARK: - Cache Statistics
    
    /// Returns the current number of images in memory cache
    var memoryCacheCount: Int {
        // NSCache doesn't provide a direct count, so we track manually
        // For now, return 0 as NSCache manages this internally
        return 0
    }
    
    /// Returns the size of disk cache in bytes
    func diskCacheSize() -> Int64 {
        guard let enumerator = fileManager.enumerator(at: cacheDirectory, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }
        
        var totalSize: Int64 = 0
        for case let fileURL as URL in enumerator {
            if let fileSize = try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                totalSize += Int64(fileSize)
            }
        }
        
        return totalSize
    }
}

