import ComposableArchitecture
import Foundation

@Reducer
struct AuthFeature {
    struct State: Equatable {
        var phone: String = ""
        var password: String = ""
        var confirmPassword: String = ""
        var firstName: String = ""
        var lastName: String = ""
        var selectedRole: UserRole = .farmer
        var isLoading: Bool = false
        var errorMessage: String?
        var showPasswordReset: Bool = false
        var resetPhone: String = ""
        var resetSuccess: Bool = false
        var isSignUp: Bool = false
    }
    
    enum Action {
        case phoneChanged(String)
        case passwordChanged(String)
        case confirmPasswordChanged(String)
        case firstNameChanged(String)
        case lastNameChanged(String)
        case roleChanged(UserRole)
        case toggleSignUpSignIn
        case signInTapped
        case signUpTapped
        case signInResponse(Result<User, Error>)
        case signUpResponse(Result<User, Error>)
        case resetPasswordTapped
        case resetPhoneChanged(String)
        case confirmResetTapped
        case resetPasswordResponse(Result<Void, Error>)
        case dismissPasswordReset
        case dismissError
    }
    
    @Dependency(\.supabaseManager) var supabaseManager
    
    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .phoneChanged(phone):
                state.phone = phone
                state.errorMessage = nil
                return .none
                
            case let .passwordChanged(password):
                state.password = password
                state.errorMessage = nil
                return .none
                
            case let .confirmPasswordChanged(password):
                state.confirmPassword = password
                state.errorMessage = nil
                return .none
                
            case let .firstNameChanged(firstName):
                state.firstName = firstName
                state.errorMessage = nil
                return .none
                
            case let .lastNameChanged(lastName):
                state.lastName = lastName
                state.errorMessage = nil
                return .none
                
            case let .roleChanged(role):
                state.selectedRole = role
                state.errorMessage = nil
                return .none
                
            case .toggleSignUpSignIn:
                state.isSignUp.toggle()
                state.errorMessage = nil
                state.phone = ""
                state.password = ""
                state.confirmPassword = ""
                state.firstName = ""
                state.lastName = ""
                return .none
                
            case .signUpTapped:
                guard !state.phone.isEmpty, !state.password.isEmpty, !state.firstName.isEmpty, !state.lastName.isEmpty else {
                    state.errorMessage = "Please fill in all fields"
                    return .none
                }
                
                guard state.password == state.confirmPassword else {
                    state.errorMessage = "Passwords do not match"
                    return .none
                }
                
                guard state.password.count >= 8 else {
                    state.errorMessage = "Password must be at least 8 characters"
                    return .none
                }
                
                // Validate phone number format
                guard PhoneValidator.validate(state.phone) else {
                    state.errorMessage = "Invalid phone number format. Please use format: +254XXXXXXXXX"
                    return .none
                }
                
                state.isLoading = true
                state.errorMessage = nil
                
                // Normalize phone number
                guard let normalizedPhone = PhoneValidator.normalize(state.phone) else {
                    state.isLoading = false
                    state.errorMessage = "Invalid phone number format"
                    return .none
                }
                
                let password = state.password
                let firstName = state.firstName
                let lastName = state.lastName
                let role = state.selectedRole
                
                return .run { send in
                    do {
                        let user = try await supabaseManager.signUp(
                            phone: normalizedPhone,
                            password: password,
                            firstName: firstName,
                            lastName: lastName,
                            role: role
                        )
                        await send(.signUpResponse(.success(user)))
                    } catch {
                        await send(.signUpResponse(.failure(error)))
                    }
                }
                
            case let .signUpResponse(.success(user)):
                state.isLoading = false
                // Sign-up success will be handled by parent AppFeature
                return .none
                
            case let .signUpResponse(.failure(error)):
                state.isLoading = false
                state.errorMessage = error.localizedDescription
                return .none
                
            case .signInTapped:
                guard !state.phone.isEmpty, !state.password.isEmpty else {
                    state.errorMessage = "Please enter both phone number and password"
                    return .none
                }
                
                // Validate phone number format
                guard PhoneValidator.validate(state.phone) else {
                    state.errorMessage = "Invalid phone number format. Please use format: +254XXXXXXXXX"
                    return .none
                }
                
                state.isLoading = true
                state.errorMessage = nil
                
                // Normalize phone number
                guard let normalizedPhone = PhoneValidator.normalize(state.phone) else {
                    state.isLoading = false
                    state.errorMessage = "Invalid phone number format"
                    return .none
                }
                
                let password = state.password
                
                return .run { send in
                    do {
                        let user = try await supabaseManager.signIn(phone: normalizedPhone, password: password)
                        await send(.signInResponse(.success(user)))
                    } catch {
                        await send(.signInResponse(.failure(error)))
                    }
                }
                
            case let .signInResponse(.success(user)):
                state.isLoading = false
                // Authentication success will be handled by parent AppFeature
                return .none
                
            case let .signInResponse(.failure(error)):
                state.isLoading = false
                state.errorMessage = error.localizedDescription
                return .none
                
            case .resetPasswordTapped:
                state.showPasswordReset = true
                state.resetPhone = state.phone
                state.resetSuccess = false
                state.errorMessage = nil
                return .none
                
            case let .resetPhoneChanged(phone):
                state.resetPhone = phone
                state.errorMessage = nil
                return .none
                
            case .confirmResetTapped:
                guard !state.resetPhone.isEmpty else {
                    state.errorMessage = "Please enter your phone number"
                    return .none
                }
                
                // Validate phone number format
                guard PhoneValidator.validate(state.resetPhone) else {
                    state.errorMessage = "Invalid phone number format. Please use format: +254XXXXXXXXX"
                    return .none
                }
                
                state.isLoading = true
                state.errorMessage = nil
                
                // Normalize phone number
                guard let normalizedPhone = PhoneValidator.normalize(state.resetPhone) else {
                    state.isLoading = false
                    state.errorMessage = "Invalid phone number format"
                    return .none
                }
                
                return .run { send in
                    do {
                        try await supabaseManager.resetPassword(phone: normalizedPhone)
                        await send(.resetPasswordResponse(.success(())))
                    } catch {
                        await send(.resetPasswordResponse(.failure(error)))
                    }
                }
                
            case .resetPasswordResponse(.success):
                state.isLoading = false
                state.resetSuccess = true
                state.errorMessage = nil
                return .none
                
            case let .resetPasswordResponse(.failure(error)):
                state.isLoading = false
                state.errorMessage = error.localizedDescription
                return .none
                
            case .dismissPasswordReset:
                state.showPasswordReset = false
                state.resetPhone = ""
                state.resetSuccess = false
                state.errorMessage = nil
                return .none
                
            case .dismissError:
                state.errorMessage = nil
                return .none
            }
        }
    }
}
