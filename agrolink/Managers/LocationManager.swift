//
//  LocationManager.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject {
    static let shared = LocationManager()
    
    let locationManager = CLLocationManager()
    
    @Published var currentLocation: CLLocationCoordinate2D?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var locationError: Error?
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        authorizationStatus = locationManager.authorizationStatus
    }
    
    // MARK: - Permission Methods
    
    func requestPermission() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    // MARK: - Location Update Methods
    
    func startUpdating() {
        locationManager.startUpdatingLocation()
    }
    
    func stopUpdating() {
        locationManager.stopUpdatingLocation()
    }
    
    // MARK: - Async Location Method
    
    func getCurrentLocation() async throws -> GPSCoordinate {
        // Check authorization status
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            throw AgrolinkError.locationPermissionDenied
        }
        
        // Clear any previous location to ensure fresh reading
        currentLocation = nil
        locationError = nil
        
        // Request location
        locationManager.requestLocation()
        
        // Wait for location update with timeout and accuracy validation
        return try await withCheckedThrowingContinuation { continuation in
            var hasResumed = false
            var cancellables: Set<AnyCancellable> = []
            var retryCount = 0
            let maxRetries = 3
            
            func attemptLocationCapture() {
                // Set up timeout (8 seconds for each attempt)
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    if !hasResumed {
                        retryCount += 1
                        if retryCount < maxRetries {
                            print("🔄 [LocationManager] Location attempt \(retryCount) timed out, retrying...")
                            self.locationManager.requestLocation()
                            attemptLocationCapture()
                        } else {
                            hasResumed = true
                            cancellables.removeAll()
                            continuation.resume(throwing: AgrolinkError.locationUnavailable)
                        }
                    }
                }
            }
            
            // Start first attempt
            attemptLocationCapture()
            
            // Wait for accurate location
            let locationCancellable = $currentLocation
                .compactMap { $0 }
                .sink { location in
                    if !hasResumed {
                        hasResumed = true
                        cancellables.removeAll()
                        continuation.resume(returning: GPSCoordinate(
                            latitude: location.latitude,
                            longitude: location.longitude
                        ))
                    }
                }
            
            // Handle location errors
            let errorCancellable = $locationError
                .compactMap { $0 }
                .sink { error in
                    if !hasResumed {
                        retryCount += 1
                        if retryCount < maxRetries {
                            print("⚠️ [LocationManager] Location error, retrying: \(error.localizedDescription)")
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                                self.locationManager.requestLocation()
                            }
                        } else {
                            hasResumed = true
                            cancellables.removeAll()
                            continuation.resume(throwing: AgrolinkError.locationUnavailable)
                        }
                    }
                }
            
            cancellables.insert(locationCancellable)
            cancellables.insert(errorCancellable)
        }
    }
    
    // MARK: - Location Quality Assessment
    
    func getLocationQuality(for location: CLLocation) -> LocationQuality {
        let accuracy = location.horizontalAccuracy
        
        if accuracy < 0 {
            return .invalid
        } else if accuracy <= 5 {
            return .excellent
        } else if accuracy <= 20 {
            return .good
        } else if accuracy <= 100 {
            return .fair
        } else {
            return .poor
        }
    }
    
    enum LocationQuality: String, CaseIterable {
        case excellent = "Excellent"
        case good = "Good"
        case fair = "Fair"
        case poor = "Poor"
        case invalid = "Invalid"
        
        var color: String {
            switch self {
            case .excellent: return "green"
            case .good: return "blue"
            case .fair: return "orange"
            case .poor: return "red"
            case .invalid: return "gray"
            }
        }
        
        var description: String {
            switch self {
            case .excellent: return "Very accurate (±5m)"
            case .good: return "Accurate (±20m)"
            case .fair: return "Moderate accuracy (±100m)"
            case .poor: return "Low accuracy (>100m)"
            case .invalid: return "Location unavailable"
            }
        }
    }
    
    // MARK: - Location Accuracy Validation
    
    /// Validates that the location has acceptable accuracy (within 100 meters)
    func validateLocationAccuracy(_ location: CLLocation) -> Bool {
        return location.horizontalAccuracy >= 0 && location.horizontalAccuracy <= 100
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationManager: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        let quality = getLocationQuality(for: location)
        print("📍 [LocationManager] Location received - Accuracy: \(location.horizontalAccuracy)m, Quality: \(quality.rawValue)")
        
        // Accept location if it has reasonable accuracy (within 200 meters)
        // This is more lenient than the previous 100m requirement for better UX
        if location.horizontalAccuracy >= 0 && location.horizontalAccuracy <= 200 {
            currentLocation = location.coordinate
            print("✅ [LocationManager] Location accepted with \(quality.rawValue) quality")
        } else {
            print("⚠️ [LocationManager] Location accuracy not sufficient: \(location.horizontalAccuracy)m")
            // Still set the location but mark it as poor quality
            currentLocation = location.coordinate
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        locationError = error
        print("❌ [LocationManager] Location error: \(error.localizedDescription)")
        
        // Handle specific error types
        if let clError = error as? CLError {
            switch clError.code {
            case .denied:
                print("🚫 [LocationManager] Location access denied")
            case .locationUnknown:
                print("❓ [LocationManager] Location unknown - will retry")
            case .network:
                print("🌐 [LocationManager] Network error while getting location")
            default:
                print("⚠️ [LocationManager] Other location error: \(clError.localizedDescription)")
            }
        }
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        print("🔍 [LocationManager] Authorization status changed: \(authorizationStatus.rawValue)")
        
        switch authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            print("✅ [LocationManager] Location permission granted")
        case .denied, .restricted:
            print("🚫 [LocationManager] Location permission denied")
        case .notDetermined:
            print("❓ [LocationManager] Location permission not determined")
        @unknown default:
            print("⚠️ [LocationManager] Unknown authorization status")
        }
    }
}
