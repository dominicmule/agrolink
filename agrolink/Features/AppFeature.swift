//
//  AppFeature.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import Foundation
import ComposableArchitecture

@Reducer
struct AppFeature {
    struct State: Equatable {
        var authState: AuthState = .unauthenticated
        var currentUser: User?
        
        // Child feature states
        var authFeatureState: AuthFeature.State = .init()
        var farmerState: FarmerFeature.State?
        var retailerState: RetailerFeature.State?
        var verifierState: VerifierFeature.State?
    }
    
    enum Action {
        case onAppear
        case appDidBecomeActive
        case authenticationCompleted(User)
        case signOut
        case signOutResponse(Result<Void, Error>)
        
        // Child feature actions
        case auth(AuthFeature.Action)
        case farmer(FarmerFeature.Action)
        case retailer(RetailerFeature.Action)
        case verifier(VerifierFeature.Action)
    }
    
    enum AuthState: Equatable {
        case unauthenticated
        case authenticated(UserRole)
    }
    
    @Dependency(\.supabaseManager) var supabaseManager
    
    var body: some ReducerOf<Self> {
        Scope(state: \.authFeatureState, action: /Action.auth) {
            AuthFeature()
        }
        
        Reduce { state, action in
            switch action {
            case .onAppear:
                // Check if user is already authenticated via existing session
                return .run { send in
                    do {
                        if let user = try await supabaseManager.getCurrentSession() {
                            await send(.authenticationCompleted(user))
                        }
                    } catch {
                        // No session or error - stay unauthenticated
                        print("ℹ️ [AppFeature] No existing session: \(error.localizedDescription)")
                    }
                }
                
            case .appDidBecomeActive:
                // Refresh data when app becomes active
                switch state.authState {
                case .authenticated(.farmer):
                    return .merge(
                        .send(.farmer(.loadDashboard)),
                        .send(.farmer(.loadListings))
                    )
                    
                case .authenticated(.retailer):
                    return .merge(
                        .send(.retailer(.loadDashboard)),
                        .send(.retailer(.loadMarketplace))
                    )
                    
                case .authenticated(.verifier):
                    return .send(.verifier(.loadPendingListings))
                    
                case .unauthenticated:
                    return .none
                }
                
            case let .authenticationCompleted(user):
                state.currentUser = user
                state.authState = .authenticated(user.role)
                
                // Initialize the appropriate feature state based on user role
                switch user.role {
                case .farmer:
                    var farmerState = FarmerFeature.State()
                    farmerState.profile = user
                    state.farmerState = farmerState
                    
                case .retailer:
                    var retailerState = RetailerFeature.State()
                    retailerState.retailerId = user.id
                    state.retailerState = retailerState
                    
                case .verifier:
                    var verifierState = VerifierFeature.State()
                    verifierState.verifierId = user.id
                    state.verifierState = verifierState
                }
                
                return .none
                
            case .signOut:
                return .run { send in
                    do {
                        try await supabaseManager.signOut()
                        await send(.signOutResponse(.success(())))
                    } catch {
                        await send(.signOutResponse(.failure(error)))
                    }
                }
                
            case .signOutResponse(.success):
                // Reset to unauthenticated state
                state.authState = .unauthenticated
                state.currentUser = nil
                state.farmerState = nil
                state.retailerState = nil
                state.verifierState = nil
                state.authFeatureState = AuthFeature.State()
                return .none
                
            case let .signOutResponse(.failure(error)):
                // Handle sign out error - for now just log it
                print("❌ [AppFeature] Sign out error: \(error.localizedDescription)")
                return .none
                
            case let .auth(.signInResponse(.success(user))):
                // Handle successful authentication from AuthFeature
                return .send(.authenticationCompleted(user))
                
            case let .auth(.signUpResponse(.success(user))):
                // Handle successful sign-up from AuthFeature
                return .send(.authenticationCompleted(user))
                
            case .auth:
                // Other auth actions are handled by AuthFeature reducer
                return .none
                
            case .farmer:
                // Farmer actions are handled by FarmerFeature reducer
                return .none
                
            case .retailer:
                // Retailer actions are handled by RetailerFeature reducer
                return .none
                
            case .verifier:
                // Verifier actions are handled by VerifierFeature reducer
                return .none
            }
        }
        .ifLet(\.farmerState, action: /Action.farmer) {
            FarmerFeature()
        }
        .ifLet(\.retailerState, action: /Action.retailer) {
            RetailerFeature()
        }
        .ifLet(\.verifierState, action: /Action.verifier) {
            VerifierFeature()
        }
    }
}
