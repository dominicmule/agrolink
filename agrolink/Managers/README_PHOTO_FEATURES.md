# Photo Upload and Caching Features

## Overview

This document describes the photo upload with retry logic and image caching features implemented for the Agrolink iOS app.

## Features Implemented

### 1. Photo Upload with Retry Logic (Task 12.1)

**Location:** `agrolink/Managers/SupabaseManager.swift`

The `uploadPhoto` method now includes:
- **Automatic retry logic** with up to 3 attempts
- **Exponential backoff** (2^attempt seconds between retries)
- **Progress tracking** via optional callback
- **Better error handling** with specific error messages

#### Usage Example:

```swift
// Basic upload
let url = try await supabaseManager.uploadPhoto(
    data: imageData,
    listingId: listingId
)

// Upload with progress tracking
let url = try await supabaseManager.uploadPhoto(
    data: imageData,
    listingId: listingId,
    progressHandler: { progress in
        print("Upload progress: \(progress * 100)%")
        // Update UI with progress
    }
)
```

#### Retry Behavior:
- **Attempt 1:** Immediate upload
- **Attempt 2:** Retry after 2 seconds if failed
- **Attempt 3:** Retry after 4 seconds if failed
- **After 3 failures:** Throws `AgrolinkError.uploadFailed`

### 2. Image Caching (Task 12.2)

**Location:** `agrolink/Managers/ImageCache.swift`

A comprehensive image caching system using NSCache with:
- **Two-tier caching:** Memory (NSCache) + Disk (FileManager)
- **Automatic memory management:** 100 image limit, 50MB memory cap
- **Memory warning handling:** Automatically clears memory cache on low memory
- **Disk persistence:** Images survive app restarts
- **Automatic downloads:** Fetches and caches images from URLs

#### Usage Example:

```swift
// Retrieve image (from cache or download)
let image = await ImageCache.shared.image(for: photoUrl)

// Manually cache an image
ImageCache.shared.cacheImage(image, for: photoUrl)

// Remove specific image
ImageCache.shared.removeImage(for: photoUrl)

// Clear all caches
ImageCache.shared.clearAllCache()

// Get cache statistics
let diskSize = ImageCache.shared.diskCacheSize()
print("Disk cache size: \(diskSize / 1024 / 1024) MB")
```

### 3. SwiftUI Integration

**Location:** `agrolink/Views/Components/CachedAsyncImage.swift`

A SwiftUI view component for easy cached image loading:

#### Usage Examples:

```swift
// Simple usage with default placeholder
CachedAsyncImage(url: listing.photoUrls[0])
    .frame(width: 200, height: 200)

// Custom content styling
CachedAsyncImage(url: listing.photoUrls[0]) { image in
    image
        .resizable()
        .aspectRatio(contentMode: .fill)
        .frame(width: 200, height: 200)
        .clipShape(RoundedRectangle(cornerRadius: 12))
}

// Custom placeholder
CachedAsyncImage(url: listing.photoUrls[0]) { image in
    image
        .resizable()
        .aspectRatio(contentMode: .fill)
} placeholder: {
    RoundedRectangle(cornerRadius: 12)
        .fill(Color.gray.opacity(0.3))
        .overlay {
            ProgressView()
        }
}
```

### 4. TCA Dependency Registration

**Location:** `agrolink/Managers/Dependencies.swift`

ImageCache is registered as a TCA dependency:

```swift
@Reducer
struct MyFeature {
    @Dependency(\.imageCache) var imageCache
    
    // Use in reducer
    func loadImage(url: String) -> Effect<Action> {
        .run { send in
            if let image = await imageCache.image(for: url) {
                await send(.imageLoaded(image))
            }
        }
    }
}
```

## Cache Management

### Memory Cache
- **Limit:** 100 images
- **Size:** 50MB maximum
- **Eviction:** Automatic on memory warning
- **Strategy:** LRU (Least Recently Used) via NSCache

### Disk Cache
- **Location:** `~/Library/Caches/ImageCache/`
- **Persistence:** Survives app restarts
- **Format:** JPEG with 0.8 compression quality
- **Eviction:** Manual via `clearDiskCache()` or `clearAllCache()`

## Performance Considerations

1. **Memory-first:** Always checks memory cache first for fastest access
2. **Disk fallback:** Falls back to disk cache if not in memory
3. **Lazy download:** Only downloads if not cached anywhere
4. **Automatic caching:** Downloaded images are automatically cached
5. **Background-safe:** All operations are async/await compatible

## Error Handling

### Upload Errors
- Network failures trigger automatic retry
- Exponential backoff prevents server overload
- Final failure throws `AgrolinkError.uploadFailed`

### Cache Errors
- Download failures return `nil` (graceful degradation)
- Disk write failures are logged but don't crash
- Missing images trigger automatic re-download

## Testing Recommendations

1. **Test retry logic:** Simulate network failures
2. **Test cache hits:** Verify images load from cache
3. **Test memory warnings:** Ensure cache clears properly
4. **Test disk persistence:** Restart app and verify cached images
5. **Test progress tracking:** Monitor upload progress callbacks

## Future Enhancements

Potential improvements for future iterations:
- Cache size limits and automatic eviction policies
- Image prefetching for better UX
- Cache analytics and monitoring
- Compressed cache format for disk space savings
- Background upload queue for offline support

