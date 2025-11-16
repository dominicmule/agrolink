//
//  Dependencies.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation
import ComposableArchitecture

// MARK: - SupabaseManager Dependency

private enum SupabaseManagerKey: DependencyKey {
    static let liveValue = SupabaseManager.shared
}

extension DependencyValues {
    var supabaseManager: SupabaseManager {
        get { self[SupabaseManagerKey.self] }
        set { self[SupabaseManagerKey.self] = newValue }
    }
}

// MARK: - LocationManager Dependency

private enum LocationManagerKey: DependencyKey {
    static let liveValue = LocationManager.shared
}

extension DependencyValues {
    var locationManager: LocationManager {
        get { self[LocationManagerKey.self] }
        set { self[LocationManagerKey.self] = newValue }
    }
}

// MARK: - ImageManager Dependency

private enum ImageManagerKey: DependencyKey {
    static let liveValue = ImageManager.shared
}

extension DependencyValues {
    var imageManager: ImageManager {
        get { self[ImageManagerKey.self] }
        set { self[ImageManagerKey.self] = newValue }
    }
}

// MARK: - ImageCache Dependency

private enum ImageCacheKey: DependencyKey {
    static let liveValue = ImageCache.shared
}

extension DependencyValues {
    var imageCache: ImageCache {
        get { self[ImageCacheKey.self] }
        set { self[ImageCacheKey.self] = newValue }
    }
}

// MARK: - NetworkMonitor Dependency

private enum NetworkMonitorKey: DependencyKey {
    static let liveValue = NetworkMonitor.shared
}

extension DependencyValues {
    var networkMonitor: NetworkMonitor {
        get { self[NetworkMonitorKey.self] }
        set { self[NetworkMonitorKey.self] = newValue }
    }
}
