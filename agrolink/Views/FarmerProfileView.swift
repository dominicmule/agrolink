//
//  FarmerProfileView.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI
import ComposableArchitecture

struct FarmerProfileView: View {
    let store: StoreOf<FarmerFeature>
    
    @State private var firstName: String = ""
    @State private var lastName: String = ""
    @State private var phone: String = ""
    @State private var mpesaNumber: String = ""
    @State private var farmLatitude: String = ""
    @State private var farmLongitude: String = ""
    @State private var isLoading: Bool = false
    @State private var showError: Bool = false
    @State private var errorMessage: String = ""
    @State private var showSuccess: Bool = false
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            Form {
                Section(header: Text("Personal Information")) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("First Name")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("Enter first name", text: $firstName)
                            .textContentType(.givenName)
                            .autocapitalization(.words)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Last Name")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("Enter last name", text: $lastName)
                            .textContentType(.familyName)
                            .autocapitalization(.words)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Phone Number")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("e.g., +254712345678", text: $phone)
                            .textContentType(.telephoneNumber)
                            .keyboardType(.phonePad)
                    }
                    
                    if !isValidPhone(phone) && !phone.isEmpty {
                        Text("Phone number must start with + and contain 10-15 digits")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                
                Section(header: Text("Payment Information")) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("M-Pesa Number")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("e.g., 0712345678", text: $mpesaNumber)
                            .keyboardType(.phonePad)
                    }
                    
                    if !isValidMpesaNumber(mpesaNumber) && !mpesaNumber.isEmpty {
                        Text("M-Pesa number must be 10 digits starting with 07 or 01")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                
                Section(header: Text("Farm Location")) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Latitude")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("e.g., -1.2921", text: $farmLatitude)
                            .keyboardType(.decimalPad)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Longitude")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("e.g., 36.8219", text: $farmLongitude)
                            .keyboardType(.decimalPad)
                    }
                    
                    if !isValidCoordinate(farmLatitude, farmLongitude) && (!farmLatitude.isEmpty || !farmLongitude.isEmpty) {
                        Text("Please enter valid latitude (-90 to 90) and longitude (-180 to 180)")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                
                Section {
                    Button {
                        saveProfile(viewStore: viewStore)
                    } label: {
                        HStack {
                            Spacer()
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle())
                            } else {
                                Text("Save Profile")
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(isLoading || !isFormValid())
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                loadProfile(from: viewStore.profile)
            }
            .alert("Error", isPresented: $showError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
            .alert("Success", isPresented: $showSuccess) {
                Button("OK") { }
            } message: {
                Text("Profile updated successfully")
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func loadProfile(from user: User?) {
        guard let user = user else { return }
        firstName = user.firstName
        lastName = user.lastName
        phone = user.phone
        mpesaNumber = user.mpesaNumber ?? ""
        if let location = user.farmLocation {
            farmLatitude = String(location.latitude)
            farmLongitude = String(location.longitude)
        }
    }
    
    private func saveProfile(viewStore: ViewStore<FarmerFeature.State, FarmerFeature.Action>) {
        guard isFormValid() else { return }
        
        isLoading = true
        
        Task {
            do {
                guard var user = viewStore.profile else {
                    throw NSError(domain: "Profile", code: 1, userInfo: [NSLocalizedDescriptionKey: "User profile not found"])
                }
                
                // Update user properties
                user.firstName = firstName
                user.lastName = lastName
                user.phone = phone
                user.mpesaNumber = mpesaNumber.isEmpty ? nil : mpesaNumber
                
                // Update farm location if provided
                if let lat = Double(farmLatitude), let lon = Double(farmLongitude) {
                    user.farmLocation = GPSCoordinate(latitude: lat, longitude: lon)
                }
                
                // Save to Supabase
                let updatedUser = try await SupabaseManager.shared.updateUser(user)
                
                await MainActor.run {
                    isLoading = false
                    showSuccess = true
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }
        }
    }
    
    private func isFormValid() -> Bool {
        return !firstName.isEmpty &&
               !lastName.isEmpty &&
               isValidPhone(phone) &&
               (mpesaNumber.isEmpty || isValidMpesaNumber(mpesaNumber)) &&
               (farmLatitude.isEmpty && farmLongitude.isEmpty || isValidCoordinate(farmLatitude, farmLongitude))
    }
    
    private func isValidPhone(_ phone: String) -> Bool {
        // Phone number should start with + and have 10-15 digits
        let phoneRegex = "^\\+[0-9]{10,15}$"
        let phonePredicate = NSPredicate(format: "SELF MATCHES %@", phoneRegex)
        return phonePredicate.evaluate(with: phone)
    }
    
    private func isValidMpesaNumber(_ number: String) -> Bool {
        // M-Pesa number should be 10 digits starting with 07 or 01
        let mpesaRegex = "^0[17][0-9]{8}$"
        let mpesaPredicate = NSPredicate(format: "SELF MATCHES %@", mpesaRegex)
        return mpesaPredicate.evaluate(with: number)
    }
    
    private func isValidCoordinate(_ latitude: String, _ longitude: String) -> Bool {
        guard let lat = Double(latitude), let lon = Double(longitude) else {
            return false
        }
        return lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180
    }
}

#Preview {
    NavigationStack {
        FarmerProfileView(
            store: Store(
                initialState: FarmerFeature.State(
                    profile: User(
                        id: UUID(),
                        firstName: "John",
                        lastName: "Doe",
                        phone: "+254712345678",
                        role: .farmer,
                        farmLocation: GPSCoordinate(latitude: -1.2921, longitude: 36.8219),
                        mpesaNumber: "0712345678",
                        createdAt: Date()
                    )
                )
            ) {
                FarmerFeature()
            }
        )
    }
}
