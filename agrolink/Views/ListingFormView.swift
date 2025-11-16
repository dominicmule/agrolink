//
//  ListingFormView.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI
import ComposableArchitecture
import PhotosUI

struct ListingFormView: View {
    let store: StoreOf<ListingFeature>
    
    // Helper function to get color for location quality
    private func qualityColor(for quality: String) -> Color {
        switch quality.lowercased() {
        case "excellent": return .green
        case "good": return .blue
        case "fair": return .orange
        case "poor": return .red
        default: return .gray
        }
    }
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Form Fields
                    VStack(alignment: .leading, spacing: 16) {
                        // Produce Type
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Produce Type")
                                .font(.headline)
                            
                            HStack {
                                Picker("Produce Type", selection: viewStore.binding(
                                    get: \.produceType,
                                    send: { .produceTypeChanged($0) }
                                )) {
                                    Text("Select...").tag("")
                                    Text("Mangoes").tag("Mangoes")
                                    Text("Pixies").tag("Pixies")
                                }
                                .pickerStyle(.menu)
                                Spacer()
                            }
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                            
                            if let error = viewStore.validationErrors.produceType {
                                Text(error)
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                        
                        // Quantity
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Quantity (kg)")
                                .font(.headline)
                            TextField("0", text: viewStore.binding(
                                get: \.quantity,
                                send: { .quantityChanged($0) }
                            ))
                            .keyboardType(.decimalPad)
                            .textFieldStyle(.roundedBorder)
                            
                            if let error = viewStore.validationErrors.quantity {
                                Text(error)
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                        
                        // Price per kg
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Price per kg (KES)")
                                .font(.headline)
                            TextField("0.00", text: viewStore.binding(
                                get: \.pricePerKg,
                                send: { .pricePerKgChanged($0) }
                            ))
                            .keyboardType(.decimalPad)
                            .textFieldStyle(.roundedBorder)
                            
                            if let error = viewStore.validationErrors.pricePerKg {
                                Text(error)
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                        
                        // Description
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Description")
                                .font(.headline)
                            TextEditor(text: viewStore.binding(
                                get: \.description,
                                send: { .descriptionChanged($0) }
                            ))
                            .frame(height: 100)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                            
                            if let error = viewStore.validationErrors.description {
                                Text(error)
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                        
                        // Dates
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Harvest Date")
                                .font(.headline)
                            DatePicker("", selection: viewStore.binding(
                                get: \.harvestDate,
                                send: { .harvestDateChanged($0) }
                            ), displayedComponents: .date)
                            .datePickerStyle(.compact)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Readiness Date")
                                .font(.headline)
                            DatePicker("", selection: viewStore.binding(
                                get: \.readinessDate,
                                send: { .readinessDateChanged($0) }
                            ), displayedComponents: .date)
                            .datePickerStyle(.compact)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Expiry Date")
                                .font(.headline)
                            DatePicker("", selection: viewStore.binding(
                                get: \.expiryDate,
                                send: { .expiryDateChanged($0) }
                            ), displayedComponents: .date)
                            .datePickerStyle(.compact)
                        }
                        
                        // Photos
                        if case .create = viewStore.mode {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Photos (up to 5)")
                                    .font(.headline)
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        ForEach(Array(viewStore.selectedImages.enumerated()), id: \.offset) { index, image in
                                            ZStack(alignment: .topTrailing) {
                                                Image(uiImage: image)
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(width: 100, height: 100)
                                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                                
                                                Button {
                                                    viewStore.send(.imageRemoved(index))
                                                } label: {
                                                    Image(systemName: "xmark.circle.fill")
                                                        .foregroundColor(.white)
                                                        .background(Circle().fill(Color.black.opacity(0.6)))
                                                }
                                                .padding(4)
                                            }
                                        }
                                        
                                        if viewStore.selectedImages.count < 5 {
                                            PhotosPicker(
                                                selection: viewStore.binding(
                                                    get: \.selectedPhotos,
                                                    send: { .photosSelected($0) }
                                                ),
                                                maxSelectionCount: 5 - viewStore.selectedImages.count,
                                                matching: .images
                                            ) {
                                                RoundedRectangle(cornerRadius: 8)
                                                    .fill(Color.gray.opacity(0.2))
                                                    .frame(width: 100, height: 100)
                                                    .overlay {
                                                        VStack {
                                                            Image(systemName: "plus")
                                                                .font(.title)
                                                            Text("Add Photo")
                                                                .font(.caption)
                                                        }
                                                        .foregroundColor(.gray)
                                                    }
                                            }
                                        }
                                    }
                                }
                                
                                if let error = viewStore.validationErrors.images {
                                    Text(error)
                                        .font(.caption)
                                        .foregroundColor(.red)
                                }
                            }
                        }
                        
                        // Location
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Location")
                                .font(.headline)
                            
                            if let location = viewStore.currentLocation {
                                VStack(spacing: 8) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("Latitude: \(location.latitude, specifier: "%.6f")")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                            Text("Longitude: \(location.longitude, specifier: "%.6f")")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.green)
                                    }
                                    
                                    // Location quality indicator
                                    if let quality = viewStore.locationQuality,
                                       let accuracy = viewStore.locationAccuracy {
                                        HStack {
                                            Circle()
                                                .fill(qualityColor(for: quality))
                                                .frame(width: 8, height: 8)
                                            Text("\(quality) accuracy (±\(Int(accuracy))m)")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                            Spacer()
                                        }
                                    }
                                }
                                .padding()
                                .background(Color.green.opacity(0.1))
                                .cornerRadius(8)
                            }
                            
                            Button {
                                viewStore.send(.captureLocationTapped)
                            } label: {
                                HStack {
                                    if viewStore.isCapturingLocation {
                                        ProgressView()
                                            .progressViewStyle(.circular)
                                            .scaleEffect(0.8)
                                        Text("Getting location...")
                                    } else {
                                        Image(systemName: viewStore.currentLocation == nil ? "location" : "location.fill")
                                        Text(viewStore.currentLocation == nil ? "Capture Location" : "Update Location")
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(viewStore.isCapturingLocation ? Color.gray : (viewStore.currentLocation == nil ? Color.blue : Color.green))
                                .foregroundColor(.white)
                                .cornerRadius(8)
                            }
                            .disabled(viewStore.isCapturingLocation)
                            
                            if let error = viewStore.validationErrors.location {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(error)
                                        .font(.caption)
                                        .foregroundColor(.red)
                                    
                                    // Show settings button if permission denied
                                    if error.contains("Settings") {
                                        Button {
                                            viewStore.send(.openLocationSettings)
                                        } label: {
                                            HStack {
                                                Image(systemName: "gear")
                                                Text("Open Settings")
                                            }
                                            .font(.caption)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(Color.blue.opacity(0.1))
                                            .foregroundColor(.blue)
                                            .cornerRadius(6)
                                        }
                                    }
                                }
                            }
                            
                            // Location help text
                            if viewStore.currentLocation == nil, case .create = viewStore.mode {
                                Text("📍 Location is required to help buyers find your produce nearby")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                    .padding(.top, 4)
                            }
                        }
                    }
                    .padding()
                    
                    // Submit Button
                    Button {
                        viewStore.send(.submitTapped)
                    } label: {
                        HStack {
                            if viewStore.isLoading {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(.white)
                            }
                            Text(viewStore.submitButtonTitle)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(viewStore.isValid ? Color.green : Color.gray)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    .disabled(!viewStore.isValid || viewStore.isLoading)
                    .padding(.horizontal)
                    
                    // Upload Progress
                    if viewStore.isUploading {
                        VStack(spacing: 8) {
                            ProgressView(value: viewStore.uploadProgress)
                            Text("Uploading photo \(viewStore.currentUploadIndex + 1) of \(viewStore.totalUploads)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle(viewStore.title)
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                viewStore.send(.onAppear)
            }
            .alert(
                "Error",
                isPresented: .constant(viewStore.errorMessage != nil),
                presenting: viewStore.errorMessage
            ) { _ in
                Button("OK") { }
            } message: { message in
                Text(message)
            }
        }
    }
}

#Preview {
    NavigationStack {
        ListingFormView(
            store: Store(initialState: ListingFeature.State(mode: .create)) {
                ListingFeature()
            }
        )
    }
}
