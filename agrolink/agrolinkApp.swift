//
//  agrolinkApp.swift
//  agrolink
//
//  Created by Dominic Mule on 15/11/2025.
//

import SwiftUI
import ComposableArchitecture

@main
struct agrolinkApp: App {
    let store = Store(initialState: AppFeature.State()) {
        AppFeature()
    }
    
    var body: some Scene {
        WindowGroup {
            AppView(store: store)
        }
    }
}
