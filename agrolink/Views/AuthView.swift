import SwiftUI
import ComposableArchitecture

struct AuthView: View {
    let store: StoreOf<AuthFeature>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            NavigationStack {
                VStack(spacing: 24) {
                    // App Logo/Title
                    VStack(spacing: 8) {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.green)
                        
                        Text("Agrolink")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Connect Farmers & Retailers")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 60)
                    .padding(.bottom, 40)
                    
                    // Sign In/Sign Up Form
                    VStack(spacing: 16) {
                        // First Name and Last Name Fields (only for sign-up)
                        if viewStore.isSignUp {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("First Name")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                TextField("Enter first name", text: viewStore.binding(
                                    get: \.firstName,
                                    send: AuthFeature.Action.firstNameChanged
                                ))
                                .textFieldStyle(.roundedBorder)
                                .textContentType(.givenName)
                                .autocapitalization(.words)
                                .disabled(viewStore.isLoading)
                            }
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Last Name")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                TextField("Enter last name", text: viewStore.binding(
                                    get: \.lastName,
                                    send: AuthFeature.Action.lastNameChanged
                                ))
                                .textFieldStyle(.roundedBorder)
                                .textContentType(.familyName)
                                .autocapitalization(.words)
                                .disabled(viewStore.isLoading)
                            }
                            
                            // Role Selection (only for sign-up)
                            VStack(alignment: .leading, spacing: 8) {
                                Text("I am a...")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                Picker("Role", selection: viewStore.binding(
                                    get: \.selectedRole,
                                    send: AuthFeature.Action.roleChanged
                                )) {
                                    ForEach(UserRole.allCases, id: \.self) { role in
                                        Text(role.displayName).tag(role)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .disabled(viewStore.isLoading)
                            }
                        }
                        
                        // Phone Number Field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Phone Number")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            TextField("Enter phone number", text: viewStore.binding(
                                get: \.phone,
                                send: AuthFeature.Action.phoneChanged
                            ))
                            .textFieldStyle(.roundedBorder)
                            .keyboardType(.phonePad)
                            .textContentType(.telephoneNumber)
                            .autocapitalization(.none)
                            .disabled(viewStore.isLoading)
                        }
                        
                        // Password Field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Password")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            SecureField("Enter password", text: viewStore.binding(
                                get: \.password,
                                send: AuthFeature.Action.passwordChanged
                            ))
                            .textFieldStyle(.roundedBorder)
                            .textContentType(.password)
                            .disabled(viewStore.isLoading)
                        }
                        
                        // Confirm Password Field (only for sign-up)
                        if viewStore.isSignUp {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Confirm Password")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                SecureField("Confirm password", text: viewStore.binding(
                                    get: \.confirmPassword,
                                    send: AuthFeature.Action.confirmPasswordChanged
                                ))
                                .textFieldStyle(.roundedBorder)
                                .textContentType(.newPassword)
                                .disabled(viewStore.isLoading)
                            }
                        }
                        
                        // Error Message
                        if let errorMessage = viewStore.errorMessage {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.red)
                                Text(errorMessage)
                                    .font(.caption)
                                    .foregroundColor(.red)
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.red.opacity(0.1))
                            .cornerRadius(8)
                        }
                        
                        // Sign In/Up Button
                        Button {
                            if viewStore.isSignUp {
                                viewStore.send(.signUpTapped)
                            } else {
                                viewStore.send(.signInTapped)
                            }
                        } label: {
                            HStack {
                                if viewStore.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                    Text(viewStore.isSignUp ? "Sign Up" : "Sign In")
                                        .fontWeight(.semibold)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                        }
                        .disabled(viewStore.isLoading)
                        
                        // Toggle Sign Up/Sign In
                        Button {
                            viewStore.send(.toggleSignUpSignIn)
                        } label: {
                            HStack {
                                Text(viewStore.isSignUp ? "Already have an account?" : "Don't have an account?")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Text(viewStore.isSignUp ? "Sign In" : "Sign Up")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.green)
                            }
                        }
                        .disabled(viewStore.isLoading)
                        
                        // Password Reset Button (only for sign-in)
                        if !viewStore.isSignUp {
                            Button {
                                viewStore.send(.resetPasswordTapped)
                            } label: {
                                Text("Forgot Password?")
                                    .font(.subheadline)
                                    .foregroundColor(.green)
                            }
                            .disabled(viewStore.isLoading)
                        }
                    }
                    .padding(.horizontal, 32)
                    
                    Spacer()
                }
                .navigationTitle("")
                .navigationBarHidden(true)
                .sheet(isPresented: viewStore.binding(
                    get: \.showPasswordReset,
                    send: { _ in AuthFeature.Action.dismissPasswordReset }
                )) {
                    PasswordResetView(store: store)
                }
            }
        }
    }
}

struct PasswordResetView: View {
    let store: StoreOf<AuthFeature>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            NavigationStack {
                VStack(spacing: 24) {
                    if viewStore.resetSuccess {
                        // Success State
                        VStack(spacing: 16) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.green)
                            
                            Text("Password Reset Sent")
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Text("Check your phone for instructions to reset your password.")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                            
                            Button {
                                viewStore.send(.dismissPasswordReset)
                            } label: {
                                Text("Done")
                                    .fontWeight(.semibold)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.green)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                            }
                            .padding(.horizontal, 32)
                            .padding(.top, 16)
                        }
                        .padding(.top, 60)
                    } else {
                        // Reset Form
                        VStack(spacing: 16) {
                            Text("Reset Password")
                                .font(.title2)
                                .fontWeight(.bold)
                                .padding(.bottom, 8)
                            
                            Text("Enter your phone number and we'll send you instructions to reset your password.")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                            
                            // Phone Number Field
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Phone Number")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                TextField("Enter phone number", text: viewStore.binding(
                                    get: \.resetPhone,
                                    send: AuthFeature.Action.resetPhoneChanged
                                ))
                                .textFieldStyle(.roundedBorder)
                                .keyboardType(.phonePad)
                                .textContentType(.telephoneNumber)
                                .autocapitalization(.none)
                                .disabled(viewStore.isLoading)
                            }
                            .padding(.horizontal, 32)
                            .padding(.top, 16)
                            
                            // Error Message
                            if let errorMessage = viewStore.errorMessage {
                                HStack {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(.red)
                                    Text(errorMessage)
                                        .font(.caption)
                                        .foregroundColor(.red)
                                    Spacer()
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.red.opacity(0.1))
                                .cornerRadius(8)
                                .padding(.horizontal, 32)
                            }
                            
                            // Reset Button
                            Button {
                                viewStore.send(.confirmResetTapped)
                            } label: {
                                HStack {
                                    if viewStore.isLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    } else {
                                        Text("Send Reset Instructions")
                                            .fontWeight(.semibold)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.green)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                            }
                            .disabled(viewStore.isLoading)
                            .padding(.horizontal, 32)
                        }
                        .padding(.top, 40)
                    }
                    
                    Spacer()
                }
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button {
                            viewStore.send(.dismissPasswordReset)
                        } label: {
                            Image(systemName: "xmark")
                                .foregroundColor(.primary)
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    AuthView(store: Store(initialState: AuthFeature.State()) {
        AuthFeature()
    })
}
