//
//  FarmerAnalyticsView.swift
//  agrolink
//
//  Created by Kiro on 16/11/2025.
//

import SwiftUI
import ComposableArchitecture

struct FarmerAnalyticsView: View {
    let store: StoreOf<FarmerFeature>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            ScrollView {
                VStack(spacing: 24) {
                    // AI Recommendations Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Image(systemName: "sparkles")
                                .font(.title2)
                                .foregroundColor(.purple)
                            Text("AI Insights")
                                .font(.title2)
                                .fontWeight(.bold)
                        }
                        .padding(.horizontal)
                        
                        AIRecommendationCard(
                            title: "Market Trends",
                            recommendation: "According to trends and market data, AI recommends planting tomatoes this season. Expected demand is 35% higher than last quarter.",
                            icon: "chart.line.uptrend.xyaxis",
                            color: .green
                        )
                        
                        AIRecommendationCard(
                            title: "Pricing Strategy",
                            recommendation: "Based on regional pricing analysis, consider pricing your maize at KES 45-50/kg for optimal competitiveness.",
                            icon: "dollarsign.circle",
                            color: .blue
                        )
                        
                        AIRecommendationCard(
                            title: "Best Time to Sell",
                            recommendation: "Historical data suggests listing your produce on Tuesdays and Wednesdays increases visibility by 28%.",
                            icon: "calendar.badge.clock",
                            color: .orange
                        )
                    }
                    
                    // Market Overview Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Market Overview")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        VStack(spacing: 12) {
                            MarketStatCard(
                                title: "Top Demand",
                                value: "Tomatoes",
                                subtitle: "+42% this week",
                                icon: "arrow.up.circle.fill",
                                color: .green
                            )
                            
                            MarketStatCard(
                                title: "Average Price",
                                value: "KES 48/kg",
                                subtitle: "Across all produce",
                                icon: "chart.bar.fill",
                                color: .blue
                            )
                            
                            MarketStatCard(
                                title: "Active Buyers",
                                value: "127",
                                subtitle: "In your region",
                                icon: "person.3.fill",
                                color: .purple
                            )
                        }
                        .padding(.horizontal)
                    }
                    
                    // Performance Metrics
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Your Performance")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        VStack(spacing: 12) {
                            PerformanceMetricRow(
                                label: "Listing Views",
                                value: "234",
                                trend: "+12%",
                                isPositive: true
                            )
                            
                            PerformanceMetricRow(
                                label: "Avg. Response Time",
                                value: "2.3 hrs",
                                trend: "-15%",
                                isPositive: true
                            )
                            
                            PerformanceMetricRow(
                                label: "Success Rate",
                                value: "87%",
                                trend: "+5%",
                                isPositive: true
                            )
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Analytics")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - AI Recommendation Card

struct AIRecommendationCard: View {
    let title: String
    let recommendation: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(color)
                
                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
            }
            
            Text(recommendation)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineSpacing(4)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(0.3), lineWidth: 1)
        )
        .padding(.horizontal)
    }
}

// MARK: - Market Stat Card

struct MarketStatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundColor(color)
                .frame(width: 50)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.title3)
                    .fontWeight(.bold)
                
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

// MARK: - Performance Metric Row

struct PerformanceMetricRow: View {
    let label: String
    let value: String
    let trend: String
    let isPositive: Bool
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.title3)
                    .fontWeight(.semibold)
            }
            
            Spacer()
            
            HStack(spacing: 4) {
                Image(systemName: isPositive ? "arrow.up" : "arrow.down")
                    .font(.caption)
                Text(trend)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .foregroundColor(isPositive ? .green : .red)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

#Preview {
    NavigationStack {
        FarmerAnalyticsView(
            store: Store(initialState: FarmerFeature.State()) {
                FarmerFeature()
            }
        )
    }
}
