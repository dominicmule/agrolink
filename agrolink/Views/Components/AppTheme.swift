//
//  AppTheme.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI

// MARK: - Color Scheme

extension Color {
    /// Primary brand colors
    struct Brand {
        static let primary = Color("BrandPrimary", bundle: nil)
        static let secondary = Color("BrandSecondary", bundle: nil)
        static let accent = Color("BrandAccent", bundle: nil)
        
        // Fallback colors if asset catalog colors are not defined
        static let primaryFallback = Color(red: 0.2, green: 0.6, blue: 0.3) // Green
        static let secondaryFallback = Color(red: 0.95, green: 0.75, blue: 0.2) // Yellow
        static let accentFallback = Color(red: 0.2, green: 0.5, blue: 0.8) // Blue
    }
    
    /// Semantic colors for different states
    struct Semantic {
        static let success = Color.green
        static let warning = Color.orange
        static let error = Color.red
        static let info = Color.blue
    }
    
    /// Status colors for verification
    struct Status {
        static let verified = Color.green
        static let pending = Color.orange
        static let rejected = Color.red
    }
    
    /// Background colors
    struct Background {
        static let primary = Color(.systemBackground)
        static let secondary = Color(.secondarySystemBackground)
        static let tertiary = Color(.tertiarySystemBackground)
        static let grouped = Color(.systemGroupedBackground)
    }
    
    /// Text colors
    struct Text {
        static let primary = Color.primary
        static let secondary = Color.secondary
        static let tertiary = Color(.tertiaryLabel)
        static let placeholder = Color(.placeholderText)
    }
}

// MARK: - Typography

extension Font {
    /// Display fonts for large headings
    struct Display {
        static let large = Font.system(size: 34, weight: .bold)
        static let medium = Font.system(size: 28, weight: .bold)
        static let small = Font.system(size: 24, weight: .bold)
    }
    
    /// Heading fonts
    struct Heading {
        static let h1 = Font.system(size: 22, weight: .bold)
        static let h2 = Font.system(size: 20, weight: .semibold)
        static let h3 = Font.system(size: 18, weight: .semibold)
        static let h4 = Font.system(size: 16, weight: .semibold)
    }
    
    /// Body fonts
    struct Body {
        static let large = Font.system(size: 17, weight: .regular)
        static let regular = Font.system(size: 15, weight: .regular)
        static let small = Font.system(size: 13, weight: .regular)
    }
    
    /// Caption fonts
    struct Caption {
        static let large = Font.system(size: 12, weight: .regular)
        static let regular = Font.system(size: 11, weight: .regular)
        static let small = Font.system(size: 10, weight: .regular)
    }
    
    /// Price display font
    static let price = Font.system(size: 20, weight: .bold)
    static let priceSmall = Font.system(size: 16, weight: .semibold)
}

// MARK: - Spacing

enum Spacing {
    /// Extra small spacing (4pt)
    static let xs: CGFloat = 4
    
    /// Small spacing (8pt)
    static let sm: CGFloat = 8
    
    /// Medium spacing (12pt)
    static let md: CGFloat = 12
    
    /// Large spacing (16pt)
    static let lg: CGFloat = 16
    
    /// Extra large spacing (24pt)
    static let xl: CGFloat = 24
    
    /// Extra extra large spacing (32pt)
    static let xxl: CGFloat = 32
    
    /// Huge spacing (48pt)
    static let huge: CGFloat = 48
}

// MARK: - Corner Radius

enum CornerRadius {
    /// Small corner radius (4pt)
    static let sm: CGFloat = 4
    
    /// Medium corner radius (8pt)
    static let md: CGFloat = 8
    
    /// Large corner radius (12pt)
    static let lg: CGFloat = 12
    
    /// Extra large corner radius (16pt)
    static let xl: CGFloat = 16
    
    /// Circular corner radius
    static let circle: CGFloat = 999
}

// MARK: - Shadow

struct ShadowStyle {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
    
    static let small = ShadowStyle(
        color: .black.opacity(0.1),
        radius: 2,
        x: 0,
        y: 1
    )
    
    static let medium = ShadowStyle(
        color: .black.opacity(0.1),
        radius: 5,
        x: 0,
        y: 2
    )
    
    static let large = ShadowStyle(
        color: .black.opacity(0.15),
        radius: 10,
        x: 0,
        y: 4
    )
    
    static let card = ShadowStyle(
        color: .black.opacity(0.1),
        radius: 8,
        x: 0,
        y: 3
    )
}

extension View {
    func shadow(_ style: ShadowStyle) -> some View {
        self.shadow(
            color: style.color,
            radius: style.radius,
            x: style.x,
            y: style.y
        )
    }
}

// MARK: - Layout Constants

enum Layout {
    /// Standard screen padding
    static let screenPadding: CGFloat = 16
    
    /// Card padding
    static let cardPadding: CGFloat = 12
    
    /// List item height
    static let listItemHeight: CGFloat = 60
    
    /// Button height
    static let buttonHeight: CGFloat = 48
    
    /// Text field height
    static let textFieldHeight: CGFloat = 44
    
    /// Image thumbnail size
    static let thumbnailSize: CGFloat = 60
    
    /// Card image height
    static let cardImageHeight: CGFloat = 180
    
    /// Icon size
    enum IconSize {
        static let small: CGFloat = 16
        static let medium: CGFloat = 24
        static let large: CGFloat = 32
        static let xlarge: CGFloat = 48
    }
}

// MARK: - Animation

enum AnimationDuration {
    static let fast: Double = 0.2
    static let normal: Double = 0.3
    static let slow: Double = 0.5
}

extension Animation {
    static let quickSpring = Animation.spring(response: 0.3, dampingFraction: 0.7)
    static let smoothSpring = Animation.spring(response: 0.4, dampingFraction: 0.8)
    static let bouncy = Animation.spring(response: 0.5, dampingFraction: 0.6)
}

// MARK: - View Modifiers

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.Background.primary)
            .cornerRadius(CornerRadius.lg)
            .shadow(.card)
    }
}

struct PrimaryButtonStyle: ViewModifier {
    let isDisabled: Bool
    
    init(isDisabled: Bool = false) {
        self.isDisabled = isDisabled
    }
    
    func body(content: Content) -> some View {
        content
            .font(.body)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: Layout.buttonHeight)
            .background(isDisabled ? Color.gray : Color.blue)
            .cornerRadius(CornerRadius.md)
            .opacity(isDisabled ? 0.6 : 1.0)
    }
}

struct TextFieldStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(Spacing.md)
            .background(Color.Background.secondary)
            .cornerRadius(CornerRadius.md)
            .frame(height: Layout.textFieldHeight)
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardStyle())
    }
    
    func primaryButtonStyle(isDisabled: Bool = false) -> some View {
        modifier(PrimaryButtonStyle(isDisabled: isDisabled))
    }
    
    func customTextFieldStyle() -> some View {
        modifier(TextFieldStyle())
    }
}

// MARK: - Preview

#Preview("Color Palette") {
    ScrollView {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            // Brand Colors
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Brand Colors")
                    .font(.Heading.h2)
                
                HStack(spacing: Spacing.md) {
                    ColorSwatch(color: .blue, name: "Primary")
                    ColorSwatch(color: .green, name: "Secondary")
                    ColorSwatch(color: .orange, name: "Accent")
                }
            }
            
            Divider()
            
            // Semantic Colors
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Semantic Colors")
                    .font(.Heading.h2)
                
                HStack(spacing: Spacing.md) {
                    ColorSwatch(color: .Semantic.success, name: "Success")
                    ColorSwatch(color: .Semantic.warning, name: "Warning")
                    ColorSwatch(color: .Semantic.error, name: "Error")
                    ColorSwatch(color: .Semantic.info, name: "Info")
                }
            }
            
            Divider()
            
            // Typography
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Typography")
                    .font(.Heading.h2)
                
                Text("Display Large")
                    .font(.Display.large)
                
                Text("Heading 1")
                    .font(.Heading.h1)
                
                Text("Heading 2")
                    .font(.Heading.h2)
                
                Text("Body Regular")
                    .font(.Body.regular)
                
                Text("Caption Regular")
                    .font(.Caption.regular)
            }
            
            Divider()
            
            // Spacing
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Spacing")
                    .font(.Heading.h2)
                
                SpacingExample(size: Spacing.xs, name: "XS (4pt)")
                SpacingExample(size: Spacing.sm, name: "SM (8pt)")
                SpacingExample(size: Spacing.md, name: "MD (12pt)")
                SpacingExample(size: Spacing.lg, name: "LG (16pt)")
                SpacingExample(size: Spacing.xl, name: "XL (24pt)")
            }
        }
        .padding(Spacing.lg)
    }
}

struct ColorSwatch: View {
    let color: Color
    let name: String
    
    var body: some View {
        VStack(spacing: Spacing.xs) {
            RoundedRectangle(cornerRadius: CornerRadius.md)
                .fill(color)
                .frame(width: 60, height: 60)
            
            Text(name)
                .font(.Caption.regular)
                .foregroundColor(.Text.secondary)
        }
    }
}

struct SpacingExample: View {
    let size: CGFloat
    let name: String
    
    var body: some View {
        HStack(spacing: Spacing.md) {
            Rectangle()
                .fill(Color.blue)
                .frame(width: size, height: 20)
            
            Text(name)
                .font(.Body.small)
        }
    }
}
