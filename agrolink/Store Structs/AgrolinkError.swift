//
//  AgrolinkError.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation

enum AgrolinkError: LocalizedError {
    case networkUnavailable
    case authenticationFailed
    case invalidCredentials
    case locationPermissionDenied
    case locationUnavailable
    case imageCompressionFailed
    case uploadFailed
    case invalidInput(String)
    case serverError(String)
    
    var errorDescription: String? {
        switch self {
        case .networkUnavailable:
            return "No internet connection. Please check your network."
        case .authenticationFailed:
            return "Authentication failed. Please try again."
        case .invalidCredentials:
            return "Invalid phone number or password."
        case .locationPermissionDenied:
            return "Location permission is required to create listings."
        case .locationUnavailable:
            return "Unable to determine your location. Please try again."
        case .imageCompressionFailed:
            return "Failed to process image. Please try another photo."
        case .uploadFailed:
            return "Upload failed. Please check your connection and try again."
        case .invalidInput(let message):
            return message
        case .serverError(let message):
            return "Server error: \(message)"
        }
    }
}
