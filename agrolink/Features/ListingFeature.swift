//
//  ListingFeature.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation
import ComposableArchitecture
import UIKit
import SwiftUI
import PhotosUI
import CoreLocation

@Reducer
struct ListingFeature {
    enum Mode: Equatable {
        case create
        case edit(ProduceListing)
    }
    
    struct State: Equatable {
        let mode: Mode
        var farmerId: UUID? // Authenticated farmer ID
        var produceType: String = ""
        var quantity: String = ""
        var pricePerKg: String = ""
        var description: String = ""
        var harvestDate: Date = Date()
        var expiryDate: Date = Date().addingTimeInterval(7 * 24 * 60 * 60) // 7 days from now
        var readinessDate: Date = Date()
        var selectedImages: [UIImage] = []
        var selectedPhotos: [PhotosPickerItem] = []
        var photoUrls: [String] = []
        var currentLocation: GPSCoordinate?
        var locationAccuracy: Double?
        var locationQuality: String?
        var isLoading: Bool = false
        var isCapturingLocation: Bool = false
        var shouldAutoCapture: Bool = true
        var uploadProgress: Double = 0.0
        var currentUploadIndex: Int = 0
        var totalUploads: Int = 0
        var errorMessage: String?
        var validationErrors: ValidationErrors = .init()
        
        struct ValidationErrors: Equatable {
            var produceType: String?
            var quantity: String?
            var pricePerKg: String?
            var description: String?
            var images: String?
            var location: String?
        }
        
        init(mode: Mode, farmerId: UUID? = nil) {
            self.mode = mode
            self.farmerId = farmerId
            
            // Pre-populate fields for edit mode
            if case .edit(let listing) = mode {
                self.produceType = listing.produceType
                self.quantity = String(format: "%.1f", listing.quantity)
                self.pricePerKg = String(format: "%.2f", listing.pricePerKg)
                self.description = listing.description
                self.harvestDate = listing.harvestDate
                self.expiryDate = listing.expiryDate
                self.readinessDate = listing.readinessDate
                self.photoUrls = listing.photoUrls
                self.currentLocation = listing.location
                self.farmerId = listing.farmerId // Use farmer ID from existing listing
                self.shouldAutoCapture = false // Don't auto-capture for edits
            }
        }
        
        var isValid: Bool {
            !produceType.isEmpty &&
            !quantity.isEmpty &&
            Double(quantity) != nil &&
            !pricePerKg.isEmpty &&
            Double(pricePerKg) != nil &&
            (mode.isEdit || (!selectedImages.isEmpty && currentLocation != nil))
        }
        
        var isUploading: Bool {
            isLoading && totalUploads > 0
        }
        
        var title: String {
            mode.isEdit ? "Edit Listing" : "Create Listing"
        }
        
        var submitButtonTitle: String {
            mode.isEdit ? "Update Listing" : "Create Listing"
        }
    }
    
    enum Action {
        case produceTypeChanged(String)
        case quantityChanged(String)
        case pricePerKgChanged(String)
        case descriptionChanged(String)
        case harvestDateChanged(Date)
        case expiryDateChanged(Date)
        case readinessDateChanged(Date)
        case imageSelected(UIImage)
        case imageRemoved(Int)
        case photosSelected([PhotosPickerItem])
        case captureLocationTapped
        case checkLocationPermission
        case locationPermissionChecked(CLAuthorizationStatus)
        case requestLocationPermission
        case locationCaptured(GPSCoordinate, Double?, String?)
        case locationCaptureFailed(String)
        case autoCaptureTapped
        case openLocationSettings
        case submitTapped
        case onAppear
        case validateFields
        case uploadPhotos([UIImage], UUID)
        case photoUploadProgress(Double, Int)
        case photosUploaded([String])
        case listingCreated(ProduceListing)
        case listingUpdated(ProduceListing)
        case errorOccurred(String)
    }
    
    @Dependency(\.supabaseManager) var supabaseManager
    @Dependency(\.locationManager) var locationManager
    @Dependency(\.imageManager) var imageManager
    
    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .onAppear:
                // Auto-capture location for create mode after a brief delay
                if case .create = state.mode, state.shouldAutoCapture {
                    return .run { send in
                        try await Task.sleep(for: .seconds(0.5))
                        await send(.autoCaptureTapped)
                    }
                }
                return .none
            case let .produceTypeChanged(value):
                state.produceType = InputSanitizer.sanitizeProduceType(value)
                state.validationErrors.produceType = nil
                return .none
                
            case let .quantityChanged(value):
                state.quantity = value
                state.validationErrors.quantity = nil
                return .none
                
            case let .pricePerKgChanged(value):
                state.pricePerKg = value
                state.validationErrors.pricePerKg = nil
                return .none
                
            case let .descriptionChanged(value):
                state.description = InputSanitizer.sanitizeDescription(value)
                state.validationErrors.description = nil
                return .none
                
            case let .harvestDateChanged(date):
                state.harvestDate = date
                return .none
                
            case let .expiryDateChanged(date):
                state.expiryDate = date
                return .none
                
            case let .readinessDateChanged(date):
                state.readinessDate = date
                return .none
                
            case let .imageSelected(image):
                guard state.selectedImages.count < 5 else {
                    state.errorMessage = "Maximum 5 images allowed"
                    return .none
                }
                state.selectedImages.append(image)
                state.validationErrors.images = nil
                return .none
                
            case let .imageRemoved(index):
                guard index < state.selectedImages.count else { return .none }
                state.selectedImages.remove(at: index)
                return .none
                
            case let .photosSelected(items):
                state.selectedPhotos = items
                return .none
                
            case .captureLocationTapped:
                print("🎯 [ListingFeature] Capture location tapped")
                return .send(.checkLocationPermission)
                
            case .autoCaptureTapped:
                // Auto-capture location when form loads for create mode
                guard case .create = state.mode, state.shouldAutoCapture else { return .none }
                state.shouldAutoCapture = false // Prevent multiple auto-captures
                return .send(.checkLocationPermission)
                
            case .checkLocationPermission:
                let status = locationManager.authorizationStatus
                print("🔍 [ListingFeature] Checking location permission, current status: \(status.rawValue)")
                return .send(.locationPermissionChecked(status))
                
            case let .locationPermissionChecked(status):
                print("📋 [ListingFeature] Location permission status: \(status.rawValue)")
                switch status {
                case .notDetermined:
                    print("❓ [ListingFeature] Permission not determined, requesting...")
                    return .send(.requestLocationPermission)
                    
                case .authorizedWhenInUse, .authorizedAlways:
                    print("✅ [ListingFeature] Permission granted, capturing location...")
                    state.isCapturingLocation = true
                    state.validationErrors.location = nil
                    return .run { send in
                        do {
                            let location = try await locationManager.getCurrentLocation()
                            
                            // Get location quality info from the current location in LocationManager
                            let currentCLLocation = locationManager.locationManager.location
                            let accuracy = currentCLLocation?.horizontalAccuracy
                            let quality = currentCLLocation.map { locationManager.getLocationQuality(for: $0) }
                            
                            await send(.locationCaptured(location, accuracy, quality?.rawValue))
                        } catch {
                            await send(.locationCaptureFailed(error.localizedDescription))
                        }
                    }
                    
                case .denied, .restricted:
                    print("🚫 [ListingFeature] Permission denied or restricted")
                    state.validationErrors.location = "Location permission is required. Please enable location access in Settings."
                    return .none
                    
                @unknown default:
                    state.validationErrors.location = "Unable to determine location permission status."
                    return .none
                }
                
            case .requestLocationPermission:
                print("🔔 [ListingFeature] Requesting location permission...")
                state.isCapturingLocation = true
                state.validationErrors.location = nil
                locationManager.requestPermission()
                
                // Wait for authorization change with a longer timeout
                return .run { [locationManager] send in
                    print("⏳ [ListingFeature] Waiting for user response to permission request...")
                    // Poll for authorization status change
                    for attempt in 0..<30 { // 30 attempts = 15 seconds max
                        try await Task.sleep(for: .seconds(0.5))
                        let currentStatus = locationManager.authorizationStatus
                        
                        if currentStatus != .notDetermined {
                            // User has responded to the permission request
                            await send(.locationPermissionChecked(currentStatus))
                            return
                        }
                        
                        if attempt == 29 {
                            // Timeout - user hasn't responded
                            await send(.locationCaptureFailed("Location permission request timed out. Please try again."))
                        }
                    }
                }
                
            case let .locationCaptured(location, accuracy, quality):
                state.isCapturingLocation = false
                state.currentLocation = location
                state.locationAccuracy = accuracy
                state.locationQuality = quality
                state.validationErrors.location = nil
                return .none
                
            case let .locationCaptureFailed(message):
                state.isCapturingLocation = false
                state.validationErrors.location = message
                return .none
                
            case .openLocationSettings:
                if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(settingsUrl)
                }
                return .none
                
            case .submitTapped:
                if case .create = state.mode {
                    let status = locationManager.authorizationStatus
                    guard status == .authorizedWhenInUse || status == .authorizedAlways else {
                        state.validationErrors.location = "Location permission is required. Please capture your location first."
                        return .none
                    }
                }
                return .send(.validateFields)
                
            case .validateFields:
                var hasErrors = false
                
                // Validate and sanitize produce type
                let sanitizedProduceType = InputSanitizer.sanitizeProduceType(state.produceType)
                if sanitizedProduceType.isEmpty {
                    state.validationErrors.produceType = "Produce type is required"
                    hasErrors = true
                } else {
                    state.produceType = sanitizedProduceType
                }
                
                // Validate and sanitize quantity
                if state.quantity.isEmpty {
                    state.validationErrors.quantity = "Quantity is required"
                    hasErrors = true
                } else if let qty = InputSanitizer.sanitizeQuantity(state.quantity) {
                    state.quantity = String(format: "%.2f", qty)
                } else {
                    state.validationErrors.quantity = "Quantity must be between 0 and 1,000,000 kg"
                    hasErrors = true
                }
                
                // Validate and sanitize price
                if state.pricePerKg.isEmpty {
                    state.validationErrors.pricePerKg = "Price is required"
                    hasErrors = true
                } else if let price = InputSanitizer.sanitizePrice(state.pricePerKg) {
                    state.pricePerKg = String(format: "%.2f", price)
                } else {
                    state.validationErrors.pricePerKg = "Price must be between 0 and 100,000 KES per kg"
                    hasErrors = true
                }
                
                // Sanitize description
                state.description = InputSanitizer.sanitizeDescription(state.description)
                
                if case .create = state.mode {
                    if state.selectedImages.isEmpty {
                        state.validationErrors.images = "At least one image is required"
                        hasErrors = true
                    }
                    
                    if state.currentLocation == nil {
                        state.validationErrors.location = "Location is required. Please capture your location."
                        hasErrors = true
                    }
                }
                
                guard !hasErrors else { return .none }
                
                state.isLoading = true
                
                switch state.mode {
                case .create:
                    state.totalUploads = state.selectedImages.count
                    state.currentUploadIndex = 0
                    state.uploadProgress = 0.0
                    let listingId = UUID()
                    return .send(.uploadPhotos(state.selectedImages, listingId))
                    
                case .edit(let originalListing):
                    // For edit mode, handle photo uploads if new photos were selected
                    if !state.selectedPhotos.isEmpty {
                        return .run { [state] send in
                            do {
                                let newUrls = try await imageManager.uploadPhotos(
                                    state.selectedPhotos,
                                    listingId: originalListing.id
                                )
                                await send(.photosUploaded(state.photoUrls + newUrls))
                            } catch {
                                await send(.errorOccurred(error.localizedDescription))
                            }
                        }
                    } else {
                        return .send(.photosUploaded(state.photoUrls))
                    }
                }
                
            case let .uploadPhotos(images, listingId):
                return .run { send in
                    do {
                        var photoUrls: [String] = []
                        
                        for (index, image) in images.enumerated() {
                            guard let imageData = imageManager.processImageForUpload(image) else {
                                throw AgrolinkError.imageCompressionFailed
                            }
                            
                            let url = try await supabaseManager.uploadPhoto(
                                data: imageData,
                                listingId: listingId,
                                progressHandler: { progress in
                                    Task {
                                        await send(.photoUploadProgress(progress, index))
                                    }
                                }
                            )
                            photoUrls.append(url)
                        }
                        
                        await send(.photosUploaded(photoUrls))
                    } catch {
                        await send(.errorOccurred(error.localizedDescription))
                    }
                }
                
            case let .photoUploadProgress(progress, index):
                state.currentUploadIndex = index
                let completedUploads = Double(index)
                let overallProgress = (completedUploads + progress) / Double(state.totalUploads)
                state.uploadProgress = overallProgress
                return .none
                
            case let .photosUploaded(photoUrls):
                guard let quantity = Double(state.quantity),
                      let pricePerKg = Double(state.pricePerKg) else {
                    state.isLoading = false
                    state.errorMessage = "Invalid form data"
                    return .none
                }
                
                switch state.mode {
                case .create:
                    guard let location = state.currentLocation else {
                        state.isLoading = false
                        state.errorMessage = "Location is required"
                        return .none
                    }
                    
                    return .run { [state] send in
                        do {
                            guard let farmerId = state.farmerId else {
                                await send(.errorOccurred("User not authenticated. Please sign in again."))
                                return
                            }
                            
                            let listing = ProduceListing(
                                id: UUID(),
                                farmerId: farmerId,
                                produceType: state.produceType,
                                quantity: quantity,
                                pricePerKg: pricePerKg,
                                description: state.description,
                                harvestDate: state.harvestDate,
                                expiryDate: state.expiryDate,
                                readinessDate: state.readinessDate,
                                location: location,
                                photoUrls: photoUrls,
                                status: .pending,
                                createdAt: Date(),
                                updatedAt: Date(),
                                verifiedBy: nil,
                                verifiedAt: nil,
                                rejectionReason: nil
                            )
                            
                            let createdListing = try await supabaseManager.createListing(listing)
                            await send(.listingCreated(createdListing))
                        } catch {
                            await send(.errorOccurred(error.localizedDescription))
                        }
                    }
                    
                case .edit(let originalListing):
                    return .run { [state] send in
                        do {
                            let updatedListing = ProduceListing(
                                id: originalListing.id,
                                farmerId: originalListing.farmerId,
                                produceType: state.produceType,
                                quantity: quantity,
                                pricePerKg: pricePerKg,
                                description: state.description,
                                harvestDate: state.harvestDate,
                                expiryDate: state.expiryDate,
                                readinessDate: state.readinessDate,
                                location: state.currentLocation ?? originalListing.location,
                                photoUrls: photoUrls,
                                status: originalListing.status,
                                createdAt: originalListing.createdAt,
                                updatedAt: Date(),
                                verifiedBy: originalListing.verifiedBy,
                                verifiedAt: originalListing.verifiedAt,
                                rejectionReason: originalListing.rejectionReason
                            )
                            
                            let result = try await supabaseManager.updateListing(updatedListing)
                            await send(.listingUpdated(result))
                        } catch {
                            await send(.errorOccurred(error.localizedDescription))
                        }
                    }
                }
                
            case .listingCreated, .listingUpdated:
                state.isLoading = false
                state.uploadProgress = 0.0
                state.currentUploadIndex = 0
                state.totalUploads = 0
                return .none
                
            case let .errorOccurred(message):
                state.isLoading = false
                state.uploadProgress = 0.0
                state.currentUploadIndex = 0
                state.totalUploads = 0
                state.errorMessage = message
                return .none
            }
        }
    }
}

// MARK: - Mode Extension

extension ListingFeature.Mode {
    var isEdit: Bool {
        if case .edit = self { return true }
        return false
    }
    
    var isCreate: Bool {
        if case .create = self { return true }
        return false
    }
}
