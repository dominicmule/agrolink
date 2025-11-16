//
//  DemandAdsListView.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI
import ComposableArchitecture

struct DemandAdsListView: View {
    let store: StoreOf<FarmerFeature>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            NavigationStack {
                Group {
                    if viewStore.isLoadingDemandAds {
                        ProgressView("Loading demand ads...")
                    } else if viewStore.demandAds.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "megaphone")
                                .font(.system(size: 60))
                                .foregroundColor(.gray)
                            Text("No Demand Ads Available")
                                .font(.headline)
                            Text("Check back later for retailer requests")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                    } else {
                        List(viewStore.demandAds) { demandAd in
                            DemandAdRow(demandAd: demandAd)
                        }
                    }
                }
                .navigationTitle("Demand Ads")
                .navigationBarTitleDisplayMode(.large)
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button(action: {
                            viewStore.send(.loadDemandAds)
                        }) {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                }
                .onAppear {
                    viewStore.send(.loadDemandAds)
                }
                .refreshable {
                    viewStore.send(.loadDemandAds)
                }
            }
        }
    }
}

struct DemandAdRow: View {
    let demandAd: DemandAd
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(demandAd.produceType)
                    .font(.headline)
                Spacer()
                Text(formattedDate(demandAd.createdAt))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            HStack {
                Label("\(String(format: "%.0f", demandAd.quantity)) kg", systemImage: "scalemass")
                    .font(.subheadline)
                Spacer()
            }
            
            HStack {
                Text("Price Range:")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Text("KES \(String(format: "%.0f", demandAd.priceRange.min)) - \(String(format: "%.0f", demandAd.priceRange.max))/kg")
                    .font(.subheadline)
                    .fontWeight(.medium)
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
        .padding(.vertical, 4)
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
