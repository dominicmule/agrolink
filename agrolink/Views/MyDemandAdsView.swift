//
//  MyDemandAdsView.swift
//  agrolink
//
//  Created by Kiro on 16/11/2025.
//

import SwiftUI
import ComposableArchitecture

struct MyDemandAdsView: View {
    let store: StoreOf<RetailerFeature>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            Group {
                if viewStore.isLoadingDemandAds {
                    ProgressView("Loading your demand ads...")
                } else if viewStore.myDemandAds.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "megaphone")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("No Demand Ads Yet")
                            .font(.headline)
                        Text("Create a demand ad to let farmers know what you need")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        Button {
                            viewStore.send(.createDemandAdTapped)
                        } label: {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Create Demand Ad")
                            }
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                        }
                    }
                    .padding()
                } else {
                    List {
                        ForEach(viewStore.myDemandAds) { demandAd in
                            MyDemandAdRow(
                                demandAd: demandAd,
                                onDelete: {
                                    viewStore.send(.deleteDemandAdTapped(demandAd.id))
                                }
                            )
                        }
                    }
                }
            }
            .navigationTitle("My Demand Ads")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        viewStore.send(.createDemandAdTapped)
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .onAppear {
                viewStore.send(.loadMyDemandAds)
            }
            .refreshable {
                viewStore.send(.loadMyDemandAds)
            }
            .sheet(isPresented: viewStore.binding(
                get: { $0.demandAdFormState != nil },
                send: { _ in .dismissDemandAdForm }
            )) {
                DemandAdFormView(store: store)
            }
        }
    }
}

struct MyDemandAdRow: View {
    let demandAd: DemandAd
    let onDelete: () -> Void
    
    @State private var showDeleteConfirmation = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(demandAd.produceType)
                        .font(.headline)
                    
                    Text(formattedDate(demandAd.createdAt))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button {
                    showDeleteConfirmation = true
                } label: {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                        .padding(8)
                        .background(Color.red.opacity(0.1))
                        .clipShape(Circle())
                }
            }
            
            HStack {
                Label("\(String(format: "%.0f", demandAd.quantity)) kg", systemImage: "scalemass")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Price Range:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("KES \(String(format: "%.0f", demandAd.priceRange.min)) - \(String(format: "%.0f", demandAd.priceRange.max))/kg")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.green)
            }
            
            if let location = demandAd.preferredLocation {
                HStack {
                    Image(systemName: "location.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("Lat: \(String(format: "%.4f", location.latitude)), Lon: \(String(format: "%.4f", location.longitude))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 8)
        .confirmationDialog(
            "Delete Demand Ad",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                onDelete()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete this demand ad? Farmers will no longer see it.")
        }
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

#Preview {
    NavigationStack {
        MyDemandAdsView(
            store: Store(initialState: RetailerFeature.State()) {
                RetailerFeature()
            }
        )
    }
}
