# Agrolink iOS App - Styling Guide

## Overview

This document provides comprehensive styling guidelines for the Agrolink iOS application. All UI components should follow these standards to ensure consistency across the app.

---

## Color Palette

### Brand Colors

- **Primary Green**: `Color.Brand.primary` - Main brand color used for primary actions and key UI elements
  - Light mode: RGB(51, 153, 76) - #339D4C
  - Dark mode: RGB(77, 179, 102) - #4DB366

- **Secondary Yellow**: `Color.Brand.secondary` - Secondary brand color for highlights and accents
  - Light mode: RGB(242, 191, 51) - #F2BF33
  - Dark mode: RGB(255, 204, 77) - #FFCC4D

- **Accent Blue**: `Color.Brand.accent` - Accent color for interactive elements
  - Light mode: RGB(51, 128, 204) - #3380CC
  - Dark mode: RGB(77, 153, 230) - #4D99E6

### Semantic Colors

- **Success**: `Color.Semantic.success` - Green for successful operations
- **Warning**: `Color.Semantic.warning` - Orange for warnings
- **Error**: `Color.Semantic.error` - Red for errors
- **Info**: `Color.Semantic.info` - Blue for informational messages

### Status Colors

- **Verified**: `Color.Status.verified` - Green for verified listings
- **Pending**: `Color.Status.pending` - Orange for pending verification
- **Rejected**: `Color.Status.rejected` - Red for rejected listings

### Background Colors

- **Primary**: `Color.Background.primary` - Main background color
- **Secondary**: `Color.Background.secondary` - Secondary background for cards
- **Tertiary**: `Color.Background.tertiary` - Tertiary background for nested elements
- **Grouped**: `Color.Background.grouped` - Background for grouped lists

### Text Colors

- **Primary**: `Color.Text.primary` - Main text color
- **Secondary**: `Color.Text.secondary` - Secondary text color
- **Tertiary**: `Color.Text.tertiary` - Tertiary text color
- **Placeholder**: `Color.Text.placeholder` - Placeholder text color

---

## Typography

### Display Fonts (Large Headings)

```swift
Font.Display.large   // 34pt, Bold
Font.Display.medium  // 28pt, Bold
Font.Display.small   // 24pt, Bold
```

### Heading Fonts

```swift
Font.Heading.h1  // 22pt, Bold
Font.Heading.h2  // 20pt, Semibold
Font.Heading.h3  // 18pt, Semibold
Font.Heading.h4  // 16pt, Semibold
```

### Body Fonts

```swift
Font.Body.large    // 17pt, Regular
Font.Body.regular  // 15pt, Regular
Font.Body.small    // 13pt, Regular
```

### Caption Fonts

```swift
Font.Caption.large    // 12pt, Regular
Font.Caption.regular  // 11pt, Regular
Font.Caption.small    // 10pt, Regular
```

### Special Purpose Fonts

```swift
Font.price       // 20pt, Bold - For displaying prices
Font.priceSmall  // 16pt, Semibold - For compact price displays
```

---

## Spacing

Use consistent spacing throughout the app:

```swift
Spacing.xs    // 4pt  - Extra small spacing
Spacing.sm    // 8pt  - Small spacing
Spacing.md    // 12pt - Medium spacing
Spacing.lg    // 16pt - Large spacing
Spacing.xl    // 24pt - Extra large spacing
Spacing.xxl   // 32pt - Extra extra large spacing
Spacing.huge  // 48pt - Huge spacing
```

### Usage Guidelines

- **xs (4pt)**: Between related inline elements
- **sm (8pt)**: Between form fields, list items
- **md (12pt)**: Card padding, section spacing
- **lg (16pt)**: Screen padding, major section spacing
- **xl (24pt)**: Between major sections
- **xxl (32pt)**: Top/bottom screen padding
- **huge (48pt)**: Empty state spacing

---

## Corner Radius

```swift
CornerRadius.sm      // 4pt  - Small elements
CornerRadius.md      // 8pt  - Buttons, text fields
CornerRadius.lg      // 12pt - Cards, images
CornerRadius.xl      // 16pt - Large cards
CornerRadius.circle  // 999pt - Circular elements
```

---

## Shadows

Use predefined shadow styles for consistency:

```swift
.shadow(.small)   // Subtle shadow for small elements
.shadow(.medium)  // Standard shadow for buttons
.shadow(.large)   // Prominent shadow for modals
.shadow(.card)    // Shadow for cards
```

---

## Layout Constants

### Standard Measurements

```swift
Layout.screenPadding     // 16pt - Standard screen edge padding
Layout.cardPadding       // 12pt - Padding inside cards
Layout.listItemHeight    // 60pt - Standard list item height
Layout.buttonHeight      // 48pt - Standard button height
Layout.textFieldHeight   // 44pt - Standard text field height
Layout.thumbnailSize     // 60pt - Image thumbnail size
Layout.cardImageHeight   // 180pt - Card image height
```

### Icon Sizes

```swift
Layout.IconSize.small   // 16pt
Layout.IconSize.medium  // 24pt
Layout.IconSize.large   // 32pt
Layout.IconSize.xlarge  // 48pt
```

---

## Animations

### Duration

```swift
AnimationDuration.fast    // 0.2s - Quick transitions
AnimationDuration.normal  // 0.3s - Standard animations
AnimationDuration.slow    // 0.5s - Slow, emphasized animations
```

### Spring Animations

```swift
Animation.quickSpring   // Fast, responsive spring
Animation.smoothSpring  // Smooth, natural spring
Animation.bouncy        // Bouncy, playful spring
```

---

## View Modifiers

### Card Style

Apply consistent card styling:

```swift
VStack {
    // Content
}
.cardStyle()
```

### Button Styles

```swift
// Primary button
Button("Sign In") { }
    .primaryButtonStyle()

// Disabled button
Button("Submit") { }
    .primaryButtonStyle(isDisabled: true)
```

### Text Field Style

```swift
TextField("Phone Number", text: $phone)
    .customTextFieldStyle()
```

---

## Component Usage

### ListingCard

Use for displaying produce listings in the marketplace:

```swift
ListingCard(
    listing: listing,
    showVerificationBadge: true,
    onTap: { /* Handle tap */ }
)
```

For compact list views:

```swift
CompactListingCard(
    listing: listing,
    showVerificationBadge: true,
    onTap: { /* Handle tap */ }
)
```

### VerificationBadge

Display verification status:

```swift
VerificationBadge(status: .verified, size: .medium)
```

Sizes available: `.tiny`, `.small`, `.medium`, `.large`

### LoadingButton

Use for actions with loading states:

```swift
LoadingButton(
    title: "Sign In",
    isLoading: viewStore.isLoading,
    isDisabled: !isFormValid,
    style: .primary
) {
    viewStore.send(.signInTapped)
}
```

Styles available: `.primary`, `.secondary`, `.destructive`, `.success`, `.outline`

### ErrorView

Display error states:

```swift
ErrorView(
    title: "Failed to Load",
    message: "Please check your connection and try again.",
    retryAction: { viewStore.send(.retry) }
)
```

For inline errors:

```swift
InlineErrorView(
    message: "Invalid phone number format",
    dismissAction: { viewStore.send(.dismissError) }
)
```

---

## Dark Mode Support

All colors automatically adapt to dark mode through the asset catalog and semantic colors. When creating custom colors:

1. Define both light and dark variants in the asset catalog
2. Use semantic colors when possible (`Color.Background.primary`, etc.)
3. Test all screens in both light and dark mode

---

## Accessibility

### Color Contrast

- Ensure text has sufficient contrast against backgrounds
- Use semantic colors that adapt to accessibility settings
- Test with increased contrast mode enabled

### Dynamic Type

- Use system fonts that scale with user preferences
- Test with larger text sizes
- Avoid fixed heights that don't accommodate larger text

### VoiceOver

- Provide meaningful labels for all interactive elements
- Use semantic HTML-like structure with proper headings
- Test navigation with VoiceOver enabled

---

## Best Practices

### DO

✅ Use predefined spacing constants
✅ Apply consistent corner radius
✅ Use semantic colors for states
✅ Follow typography hierarchy
✅ Test in both light and dark mode
✅ Use reusable components
✅ Apply consistent shadows

### DON'T

❌ Use hardcoded spacing values
❌ Mix different corner radius styles
❌ Use arbitrary colors
❌ Create custom fonts without reason
❌ Ignore dark mode
❌ Duplicate component code
❌ Apply inconsistent shadows

---

## Examples

### Form Layout

```swift
VStack(spacing: Spacing.md) {
    TextField("Phone Number", text: $phone)
        .customTextFieldStyle()
    
    TextField("Password", text: $password)
        .customTextFieldStyle()
    
    LoadingButton(
        title: "Sign In",
        isLoading: isLoading,
        style: .primary
    ) {
        // Handle sign in
    }
}
.padding(Spacing.lg)
```

### Card Layout

```swift
VStack(alignment: .leading, spacing: Spacing.md) {
    Text("Total Earnings")
        .font(.Heading.h3)
    
    Text("KES 45,000")
        .font(.price)
        .foregroundColor(.Brand.primary)
    
    Text("From 12 listings")
        .font(.Body.small)
        .foregroundColor(.Text.secondary)
}
.padding(Layout.cardPadding)
.cardStyle()
```

### List Item

```swift
HStack(spacing: Spacing.md) {
    Image(systemName: "leaf.fill")
        .font(.system(size: Layout.IconSize.medium))
        .foregroundColor(.Brand.primary)
    
    VStack(alignment: .leading, spacing: Spacing.xs) {
        Text("Tomatoes")
            .font(.Heading.h4)
        
        Text("500 kg available")
            .font(.Body.small)
            .foregroundColor(.Text.secondary)
    }
    
    Spacer()
    
    VerificationBadge(status: .verified, size: .small)
}
.padding(Spacing.sm)
```

---

## Resources

- **AppTheme.swift**: Core styling definitions
- **Components folder**: Reusable UI components
- **Assets.xcassets**: Color and image assets

---

**Last Updated**: November 15, 2025
**Version**: 1.0
