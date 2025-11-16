//
//  GPSCoordinate.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation
import CoreLocation

struct GPSCoordinate: Codable, Equatable {
    let latitude: Double
    let longitude: Double
    
    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    // MARK: - Distance Calculation
    
    /// Calculate distance to another coordinate using Haversine formula
    /// - Parameter other: The other GPS coordinate
    /// - Returns: Distance in kilometers
    func distance(to other: GPSCoordinate) -> Double {
        return distanceInKilometers(to: other)
    }
    
    /// Calculate distance using Haversine formula
    /// - Parameter other: The other GPS coordinate
    /// - Returns: Distance in kilometers
    private func distanceInKilometers(to other: GPSCoordinate) -> Double {
        let earthRadiusKm = 6371.0
        
        let lat1Rad = latitude * .pi / 180
        let lat2Rad = other.latitude * .pi / 180
        let deltaLatRad = (other.latitude - latitude) * .pi / 180
        let deltaLonRad = (other.longitude - longitude) * .pi / 180
        
        let a = sin(deltaLatRad / 2) * sin(deltaLatRad / 2) +
                cos(lat1Rad) * cos(lat2Rad) *
                sin(deltaLonRad / 2) * sin(deltaLonRad / 2)
        
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        
        return earthRadiusKm * c
    }
    
    /// Calculate distance in meters
    /// - Parameter other: The other GPS coordinate
    /// - Returns: Distance in meters
    func distanceInMeters(to other: GPSCoordinate) -> Double {
        return distanceInKilometers(to: other) * 1000
    }
    
    /// Format distance for display
    /// - Parameter other: The other GPS coordinate
    /// - Returns: Formatted distance string (e.g., "5.2 km" or "850 m")
    func formattedDistance(to other: GPSCoordinate) -> String {
        let distanceKm = distance(to: other)
        
        if distanceKm < 1 {
            let distanceM = Int(distanceKm * 1000)
            return "\(distanceM) m"
        } else {
            return String(format: "%.1f km", distanceKm)
        }
    }
}
