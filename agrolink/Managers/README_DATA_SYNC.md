# Data Synchronization and Error Handling

This document describes the data synchronization, error handling, and loading state features implemented in the Agrolink iOS app.

## Overview

Task 14 implemented comprehensive data synchronization and error handling features to ensure a robust user experience with proper network handling, automatic data refresh, and visual feedback through loading states.

## Features Implemented

### 14.1 Network Error Handling

#### NetworkMonitor
- **Location**: `agrolink/Managers/NetworkMonitor.swift`
- **Purpose**: Monitors network connectivity status in real-time
- **Features**:
  - Real-time network status monitoring using `NWPathMonitor`
  - Connection type detection (WiFi, Cellular, Ethernet)
  - Network availability check before API calls
  - Throws `AgrolinkError.networkUnavailable` when offline

#### Retry Logic in SupabaseManager
- **Enhanced**: `agrolink/Managers/SupabaseManager.swift`
- **Features**:
  - `executeWithRetry()` method for all database operations
  - Automatic retry with exponential backoff (max 3 attempts)
  - Network check before each operation
  - Delay calculation: 2^attempt seconds (2s, 4s, 8s)
  - Applied to all CRUD operations:
    - Authentication (signIn, signOut, resetPassword)
    - User operations (fetchUser, updateUser)
    - Listing operations (fetch, create, update, delete)
    - Verification operations
    - Demand ad operations
    - Photo storage operations

#### Error Messages
- Clear, user-friendly error messages via `AgrolinkError`
- Network unavailable: "No internet connection. Please check your network."
- Upload failed: "Upload failed. Please check your connection and try again."
- Server errors with descriptive messages

### 14.2 Data Refresh

#### Pull-to-Refresh
Added `.refreshable` modifier to all list views:
- **FarmerDashboardView**: Refreshes dashboard stats and listings
- **RetailerDashboardView**: Refreshes recommended listings
- **MarketplaceView**: Refreshes marketplace listings with current filters
- **VerifierView**: Refreshes pending listings
- **DemandAdsListView**: Refreshes demand ads

#### Automatic Foreground Refresh
- **AppFeature**: Added `appDidBecomeActive` action
- **AppView**: Monitors `scenePhase` environment variable
- **Behavior**: When app returns to foreground, automatically refreshes:
  - Farmer: Dashboard and listings
  - Retailer: Dashboard and marketplace
  - Verifier: Pending listings

#### Manual Refresh Buttons
- DemandAdsListView includes a manual refresh button in toolbar
- All views support pull-to-refresh gesture

### 14.3 Loading States

#### Loading Components
- **Location**: `agrolink/Views/Components/LoadingComponents.swift`
- **Components**:

##### Skeleton Screens
1. **SkeletonListItem**: For list rows with image, title, and details
2. **SkeletonListingCard**: For marketplace listing cards
3. **SkeletonDashboardCard**: For dashboard stat cards
4. **Shimmer Effect**: Animated gradient overlay for skeleton views

##### Progress Indicators
1. **CircularProgressView**: Circular progress with percentage
2. **LinearProgressView**: Linear progress bar
3. **UploadProgressView**: File upload progress with filename
4. **LoadingOverlay**: Full-screen loading with message

#### Implementation in Views

##### FarmerDashboardView
- Skeleton dashboard cards during initial load
- Loading overlay for async operations
- Error alerts for failed operations

##### RetailerDashboardView
- Pull-to-refresh support
- Loading states for recommendations

##### MarketplaceView
- Skeleton listing cards during initial load
- Loading indicator while filtering
- Empty state when no listings found

##### VerifierView
- Skeleton list items during initial load
- Loading states for verification actions

##### CreateListingView
- Upload progress tracking with `uploadProgress` state
- Shows current photo being uploaded (e.g., "Uploading photo 2 of 5...")
- Overall progress percentage
- Loading overlay during photo upload
- Disabled submit button during upload

#### Photo Upload Progress
- **CreateListingFeature**: Enhanced with upload tracking
  - `uploadProgress`: Overall progress (0.0 to 1.0)
  - `currentUploadIndex`: Current photo being uploaded
  - `totalUploads`: Total number of photos
  - `photoUploadProgress` action for real-time updates
- **SupabaseManager**: Progress callback in `uploadPhoto()`
- **Visual Feedback**: Loading overlay with progress message

## Usage Examples

### Network Check
```swift
// Automatic in all SupabaseManager methods
let listings = try await supabaseManager.fetchListings()
// Throws AgrolinkError.networkUnavailable if offline
```

### Pull-to-Refresh
```swift
.refreshable {
    viewStore.send(.loadDashboard)
}
```

### Skeleton Loading
```swift
if viewStore.isLoading && viewStore.listings.isEmpty {
    List {
        ForEach(0..<5, id: \.self) { _ in
            SkeletonListItem()
        }
    }
}
```

### Upload Progress
```swift
if viewStore.isUploading {
    LoadingOverlay(
        message: "Uploading photo \(viewStore.currentUploadIndex + 1) of \(viewStore.totalUploads)...\n\(Int(viewStore.uploadProgress * 100))%"
    )
}
```

## Benefits

1. **Improved User Experience**
   - Clear feedback during operations
   - Graceful handling of network issues
   - Automatic recovery with retry logic

2. **Better Performance**
   - Automatic data refresh on app foreground
   - Efficient network usage with retry logic
   - Visual feedback prevents user confusion

3. **Robust Error Handling**
   - Network availability checks
   - Exponential backoff prevents server overload
   - User-friendly error messages

4. **Professional UI**
   - Skeleton screens reduce perceived loading time
   - Progress indicators for long operations
   - Consistent loading patterns across app

## Testing Recommendations

1. **Network Scenarios**
   - Test with airplane mode
   - Test with poor network connection
   - Test network switching (WiFi to cellular)

2. **Loading States**
   - Verify skeleton screens appear during initial load
   - Check progress indicators during uploads
   - Confirm loading overlays block interaction

3. **Refresh Functionality**
   - Test pull-to-refresh on all list views
   - Verify automatic refresh on app foreground
   - Check manual refresh buttons

4. **Error Handling**
   - Verify error messages display correctly
   - Test retry logic with intermittent network
   - Confirm graceful degradation

## Future Enhancements

1. **Offline Mode**
   - Cache data locally for offline viewing
   - Queue operations for when network returns
   - Sync changes when connection restored

2. **Advanced Progress**
   - Detailed upload speed information
   - Estimated time remaining
   - Pause/resume upload capability

3. **Smart Refresh**
   - Only refresh changed data
   - Differential updates
   - Background refresh with notifications

4. **Enhanced Monitoring**
   - Network quality indicators
   - Connection speed detection
   - Adaptive retry strategies
