//
//  AppView.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI
import ComposableArchitecture

struct AppView: View {
    let store: StoreOf<AppFeature>
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            Group {
                switch viewStore.authState {
                case .unauthenticated:
                    // Show authentication view when not authenticated
                    AuthView(store: store.scope(
                        state: \.authFeatureState,
                        action: AppFeature.Action.auth
                    ))
                    
                case .authenticated(let role):
                    // Show role-specific view when authenticated
                    roleSpecificView(for: role, viewStore: viewStore)
                }
            }
            .onAppear {
                viewStore.send(.onAppear)
            }
            .onChange(of: scenePhase) { oldPhase, newPhase in
                if newPhase == .active && oldPhase != .active {
                    // App became active, refresh data
                    viewStore.send(.appDidBecomeActive)
                }
            }
        }
    }
    
    @ViewBuilder
    private func roleSpecificView(for role: UserRole, viewStore: ViewStoreOf<AppFeature>) -> some View {
        switch role {
        case .farmer:
            if viewStore.farmerState != nil {
                IfLetStore(
                    store.scope(state: \.farmerState, action: \.farmer)
                ) { farmerStore in
                    FarmerRootView(
                        store: farmerStore,
                        onSignOut: {
                            viewStore.send(.signOut)
                        }
                    )
                }
            } else {
                Text("Loading farmer view...")
            }
            
        case .retailer:
            if viewStore.retailerState != nil {
                IfLetStore(
                    store.scope(state: \.retailerState, action: \.retailer)
                ) { retailerStore in
                    RetailerRootView(
                        store: retailerStore,
                        onSignOut: {
                            viewStore.send(.signOut)
                        }
                    )
                }
            } else {
                Text("Loading retailer view...")
            }
            
        case .verifier:
            if viewStore.verifierState != nil {
                IfLetStore(
                    store.scope(state: \.verifierState, action: \.verifier)
                ) { verifierStore in
                    VerifierRootView(
                        store: verifierStore,
                        onSignOut: {
                            viewStore.send(.signOut)
                        }
                    )
                }
            } else {
                Text("Loading verifier view...")
            }
        }
    }
}

// MARK: - Farmer Root View

struct FarmerRootView: View {
    let store: StoreOf<FarmerFeature>
    let onSignOut: () -> Void
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            TabView {
                FarmerDashboardView(store: store)
                    .tabItem {
                        Label("Dashboard", systemImage: "house.fill")
                    }
                
                FarmerProfileView(store: store)
                    .tabItem {
                        Label("Profile", systemImage: "person.fill")
                    }
                
                SettingsView(onSignOut: onSignOut)
                    .tabItem {
                        Label("Settings", systemImage: "gearshape.fill")
                    }
            }
        }
    }
}

// MARK: - Retailer Root View

struct RetailerRootView: View {
    let store: StoreOf<RetailerFeature>
    let onSignOut: () -> Void
    
    var body: some View {
        TabView {
            RetailerDashboardView(store: store)
                .tabItem {
                    Label("Dashboard", systemImage: "house.fill")
                }
            
            MarketplaceView(store: store)
                .tabItem {
                    Label("Marketplace", systemImage: "cart.fill")
                }
            
            SettingsView(onSignOut: onSignOut)
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
    }
}

// MARK: - Verifier Root View

struct VerifierRootView: View {
    let store: StoreOf<VerifierFeature>
    let onSignOut: () -> Void
    
    var body: some View {
        TabView {
            VerifierView(store: store)
                .tabItem {
                    Label("Pending", systemImage: "checkmark.seal.fill")
                }
            
            SettingsView(onSignOut: onSignOut)
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
    }
}

// MARK: - Settings View

struct SettingsView: View {
    let onSignOut: () -> Void
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button(role: .destructive) {
                        onSignOut()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.right.square")
                            Text("Sign Out")
                        }
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    AppView(store: Store(initialState: AppFeature.State()) {
        AppFeature()
    })
}
