# Agrolink UI Components

This folder contains all reusable UI components for the Agrolink iOS application.

## Components

### Core Components

1. **ListingCard.swift**
   - `ListingCard`: Full-featured card for displaying produce listings
   - `CompactListingCard`: Compact variant for list views
   - Displays produce type, price, quantity, readiness date, and verification status
   - Supports photo display with caching
   - Includes tap gesture handling

2. **VerificationBadge.swift**
   - `VerificationBadge`: Badge component for verification status
   - `VerificationIcon`: Icon-only variant
   - `VerificationStatusRow`: Full-width status row with notes
   - Supports multiple sizes: tiny, small, medium, large
   - Color-coded for verified, pending, and rejected states

3. **LoadingButton.swift**
   - `LoadingButton`: Standard button with loading state
   - `IconLoadingButton`: Button with icon support
   - `CompactLoadingButton`: Compact variant for inline actions
   - `FloatingActionButton`: Circular FAB with loading state
   - Multiple styles: primary, secondary, destructive, success, outline

4. **ErrorView.swift**
   - `ErrorView`: Full-screen error display with retry action
   - `InlineErrorView`: Compact inline error for forms
   - `NetworkErrorView`: Specialized for network errors
   - `EmptyStateView`: Empty state display with optional action
   - `AlertBanner`: Dismissible alert banner
   - `FieldErrorView`: Small error for form field validation
   - Supports error, warning, success, and info types

### Loading Components

5. **LoadingComponents.swift**
   - `SkeletonListItem`: Skeleton placeholder for list items
   - `SkeletonListingCard`: Skeleton for listing cards
   - `SkeletonDashboardCard`: Skeleton for dashboard cards
   - `CircularProgressView`: Circular progress with percentage
   - `LinearProgressView`: Linear progress bar
   - `UploadProgressView`: Upload progress with file info
   - `LoadingOverlay`: Full-screen loading overlay
   - Shimmer animation effect

### Image Components

6. **CachedAsyncImage.swift**
   - Async image loading with caching support
   - Integrates with ImageCache manager
   - Customizable content and placeholder views

### Styling System

7. **AppTheme.swift**
   - Complete color palette (brand, semantic, status, background, text)
   - Typography system (display, heading, body, caption fonts)
   - Spacing constants (xs, sm, md, lg, xl, xxl, huge)
   - Corner radius values
   - Shadow styles
   - Layout constants
   - Animation durations and spring animations
   - View modifiers for consistent styling

8. **STYLING_GUIDE.md**
   - Comprehensive styling guidelines
   - Color palette documentation
   - Typography hierarchy
   - Spacing and layout standards
   - Component usage examples
   - Dark mode support guidelines
   - Accessibility best practices

## Usage Examples

### Listing Card

```swift
ListingCard(
    listing: produceListing,
    showVerificationBadge: true,
    onTap: {
        // Handle tap
    }
)
```

### Verification Badge

```swift
VerificationBadge(status: .verified, size: .medium)
```

### Loading Button

```swift
LoadingButton(
    title: "Submit",
    isLoading: viewStore.isLoading,
    style: .primary
) {
    viewStore.send(.submitTapped)
}
```

### Error View

```swift
if let error = viewStore.errorMessage {
    ErrorView(
        message: error,
        retryAction: { viewStore.send(.retry) }
    )
}
```

### Skeleton Loading

```swift
if viewStore.isLoading {
    List {
        ForEach(0..<5, id: \.self) { _ in
            SkeletonListItem()
        }
    }
} else {
    // Actual content
}
```

## Styling

All components follow the styling guidelines defined in `AppTheme.swift` and documented in `STYLING_GUIDE.md`.

### Key Principles

- Consistent spacing using `Spacing` constants
- Semantic colors for different states
- Typography hierarchy for readability
- Dark mode support out of the box
- Accessibility-friendly design
- Reusable and composable components

## Color Assets

Brand colors are defined in the Assets.xcassets catalog:

- **BrandPrimary**: Green (#339D4C) - Main brand color
- **BrandSecondary**: Yellow (#F2BF33) - Secondary highlights
- **BrandAccent**: Blue (#3380CC) - Interactive elements
- **AccentColor**: Uses BrandPrimary for system accent

## Testing

All components include SwiftUI previews for easy testing and iteration. Use Xcode's preview canvas to view and test components in different states.

## Contributing

When adding new components:

1. Follow the established naming conventions
2. Use the styling system from `AppTheme.swift`
3. Include SwiftUI previews
4. Support both light and dark mode
5. Consider accessibility
6. Document usage in this README

---

**Last Updated**: November 15, 2025
