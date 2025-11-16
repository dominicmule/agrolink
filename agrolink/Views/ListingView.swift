//
//  ListingView.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI
import ComposableArchitecture
import PhotosUI

struct ListingView: View {
    let store: StoreOf<ListingFeature>
    
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            Form {
                // Produce Information
                Section("Produce Information") {
                    VStack(alignment: .leading, spacing: 4) {
                        Picker("Produce Type", selection: viewStore.binding(
                            get: \.produceType,
                            send: ListingFeature.Action.produceTypeChanged
                        )) {
                            Text("Select...").tag("")
                            Text("Mangoes").tag("Mangoes")
                            Text("Pixies").tag("Pixies")
                        }
                        
                        if let error = viewStore.validationErrors.produceType {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("Quantity (kg)", text: viewStore.binding(
                            get: \.quantity,
                            send: ListingFeature.Action.quantityChanged
                        ))
                        .keyboardType(.decimalPad)
                        
                        if let error = viewStore.validationErrors.quantity {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("Price per kg (KES)", text: viewStore.binding(
                            get: \.pricePerKg,
                            send: ListingFeature.Action.pricePerKgChanged
                        ))
                        .keyboardType(.decimalPad)
                        
                        if let error = viewStore.validationErrors.pricePerKg {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                    
                    TextField("Description", text: viewStore.binding(
                        get: \.description,
                        send: ListingFeature.Action.descriptionChanged
                    ), axis: .vertical)
                    .lineLimit(3...6)
                }
                
                // Dates
                Section("Dates") {
                    DatePicker(
                        "Harvest Date",
                        selection: viewStore.binding(
                            get: \.harvestDate,
                            send: ListingFeature.Action.harvestDateChanged
                        ),
                        displayedComponents: .date
                    )
                    
                    DatePicker(
                        "Expiry Date",
                        selection: viewStore.binding(
                            get: \.expiryDate,
                            send: ListingFeature.Action.expiryDateChanged
                        ),
                        displayedComponents: .date
                    )
                    
                    DatePicker(
                        "Readiness Date",
                        selection: viewStore.binding(
                            get: \.readinessDate,
                            send: ListingFeature.Action.readinessDateChanged
                        ),
                        in: Date()...,
                        displayedComponents: .date
                    )
                }
                
                // Photos
                Section {
                    // Show existing photos for edit mode
                    if !viewStore.photoUrls.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(viewStore.photoUrls, id: \.self) { url in
                                    AsyncImage(url: URL(string: url)) { image in
                                        image
                                            .resizable()
                                            .scaledToFill()
                                    } placeholder: {
                                        ProgressView()
                                    }
                                    .frame(width: 100, height: 100)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                    }
                    
                    // Photo picker for create mode
                    if case .create = viewStore.mode {
                        VStack(alignment: .leading, spacing: 8) {
                            PhotosPicker(
                                selection: $selectedPhotoItems,
                                maxSelectionCount: 5 - viewStore.selectedImages.count,
                                matching: .images
                            ) {
                                Label("Add Photos (Max 5)", systemImage: "photo.on.rectangle.angled")
                            }
                            .disabled(viewStore.selectedImages.count >= 5)
                            .onChange(of: selectedPhotoItems) { _, newItems in
                                Task {
                                    for item in newItems {
                                        if let data = try? await item.loadTransferable(type: Data.self),
                                           let image = UIImage(data: data) {
                                            viewStore.send(.imageSelected(image))
                                        }
                                    }
                                    selectedPhotoItems = []
                                }
                            }
                            
                            if let error = viewStore.validationErrors.images {
                                Text(error)
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                            
                            // Display selected images
                            if !viewStore.selectedImages.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        ForEach(Array(viewStore.selectedImages.enumerated()), id: \.offset) { index, image in
                                            ImageThumbnail(image: image) {
                                                viewStore.send(.imageRemoved(index))
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    } else {
                        // Photo picker for edit mode
                        PhotosPicker(
                            selection: viewStore.binding(
                                get: \.selectedPhotos,
                                send: ListingFeature.Action.photosSelected
                            ),
                            maxSelectionCount: 5,
                            matching: .images
                        ) {
                            Label("Add More Photos", systemImage: "photo.on.rectangle.angled")
                        }
                    }
                } header: {
                    if case .create = viewStore.mode {
                        Text("Photos (\(viewStore.selectedImages.count)/5)")
                    } else {
                        Text("Photos")
                    }
                }
                
                // Location (only for create mode)
                if case .create = viewStore.mode {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Button(action: {
                                viewStore.send(.captureLocationTapped)
                            }) {
                                HStack {
                                    Image(systemName: viewStore.currentLocation != nil ? "checkmark.circle.fill" : "location.circle")
                                        .foregroundColor(viewStore.currentLocation != nil ? .green : .blue)
                                    
                                    if viewStore.isCapturingLocation {
                                        ProgressView()
                                            .padding(.leading, 4)
                                        Text("Capturing location...")
                                            .foregroundColor(.secondary)
                                    } else if let location = viewStore.currentLocation {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Location captured ✓")
                                                .foregroundColor(.primary)
                                                .fontWeight(.medium)
                                            Text("Lat: \(location.latitude, specifier: "%.4f"), Lon: \(location.longitude, specifier: "%.4f")")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                    } else {
                                        Text("Capture Location")
                                            .foregroundColor(.blue)
                                    }
                                    
                                    Spacer()
                                }
                            }
                            .disabled(viewStore.isCapturingLocation)
                            
                            if let error = viewStore.validationErrors.location {
                                Text(error)
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                            
                            Text("Location is required to help retailers find your produce.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    } header: {
                        Text("Location (Required)")
                    }
                }
                
                // Submit Button
                Section {
                    LoadingButton(
                        title: viewStore.submitButtonTitle,
                        isLoading: viewStore.isLoading
                    ) {
                        viewStore.send(.submitTapped)
                    }
                }
                
                if let errorMessage = viewStore.errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle(viewStore.title)
            .navigationBarTitleDisplayMode(.inline)
            .overlay {
                if viewStore.isUploading {
                    LoadingOverlay(
                        message: "Uploading photo \(viewStore.currentUploadIndex + 1) of \(viewStore.totalUploads)...\n\(Int(viewStore.uploadProgress * 100))%"
                    )
                }
            }
        }
    }
}

#Preview("Create Mode") {
    NavigationStack {
        ListingView(
            store: Store(initialState: ListingFeature.State(mode: .create)) {
                ListingFeature()
            }
        )
    }
}
