//
//  MyOrdersView.swift
//  agrolink
//
//  Created by Kiro on 16/11/2025.
//

import SwiftUI
import ComposableArchitecture

struct MyOrdersView: View {
    let retailerId: UUID
    @State private var orders: [Order] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            Group {
                if isLoading {
                    ProgressView("Loading orders...")
                } else if let error = errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundColor(.red)
                        Text(error)
                            .multilineTextAlignment(.center)
                        Button("Retry") {
                            Task { await loadOrders() }
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding()
                } else if orders.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "cart")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("No orders yet")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        Text("Your purchase orders will appear here")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(orders) { order in
                            NavigationLink {
                                OrderDetailView(order: order)
                            } label: {
                                OrderRow(order: order)
                            }
                        }
                    }
                }
            }
            .navigationTitle("My Orders")
            .task {
                await loadOrders()
            }
            .refreshable {
                await loadOrders()
            }
        }
    }
    
    private func loadOrders() async {
        isLoading = true
        errorMessage = nil
        do {
            orders = try await SupabaseManager.shared.fetchOrders(retailerId: retailerId)
        } catch {
            errorMessage = "Failed to load orders: \(error.localizedDescription)"
        }
        isLoading = false
    }
}

struct OrderRow: View {
    let order: Order
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Order #\(order.id.uuidString.prefix(8))")
                    .font(.headline)
                Spacer()
                OrderStatusBadge(status: order.status)
            }
            
            HStack {
                Text("Amount:")
                    .foregroundColor(.secondary)
                Text(String(format: "KES %.2f", order.totalAmount))
                    .fontWeight(.semibold)
                    .foregroundColor(.green)
            }
            .font(.subheadline)
            
            HStack {
                Text("Quantity:")
                    .foregroundColor(.secondary)
                Text(String(format: "%.1f kg", order.quantity))
            }
            .font(.caption)
            
            HStack {
                Text("Payment:")
                    .foregroundColor(.secondary)
                PaymentStatusBadge(status: order.paymentStatus)
            }
            .font(.caption)
            
            Text(order.createdAt, style: .relative)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct OrderStatusBadge: View {
    let status: OrderStatus
    
    var body: some View {
        Text(status.rawValue.capitalized)
            .font(.caption)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(backgroundColor)
            .foregroundColor(.white)
            .cornerRadius(6)
    }
    
    private var backgroundColor: Color {
        switch status {
        case .pending: return .orange
        case .confirmed: return .blue
        case .pickedUp: return .purple
        case .inTransit: return .indigo
        case .delivered: return .green
        case .cancelled: return .red
        }
    }
}

struct PaymentStatusBadge: View {
    let status: PaymentStatus
    
    var body: some View {
        Text(status.rawValue.capitalized)
            .font(.caption)
            .fontWeight(.medium)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(backgroundColor.opacity(0.2))
            .foregroundColor(backgroundColor)
            .cornerRadius(4)
    }
    
    private var backgroundColor: Color {
        switch status {
        case .pending: return .gray
        case .processing: return .orange
        case .completed: return .green
        case .failed: return .red
        case .refunded: return .purple
        }
    }
}

struct OrderDetailView: View {
    let order: Order
    @State private var listing: ProduceListing?
    @State private var isLoading = true
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Order Info
                VStack(alignment: .leading, spacing: 12) {
                    Text("Order Details")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    InfoRow(label: "Order ID", value: order.id.uuidString)
                    InfoRow(label: "Status", value: order.status.rawValue.capitalized)
                    InfoRow(label: "Payment Status", value: order.paymentStatus.rawValue.capitalized)
                    
                    if let reference = order.paymentReference {
                        InfoRow(label: "Payment Reference", value: reference)
                    }
                    
                    InfoRow(label: "Quantity", value: String(format: "%.1f kg", order.quantity))
                    InfoRow(label: "Price per kg", value: String(format: "KES %.2f", order.pricePerKg))
                    InfoRow(label: "Total Amount", value: String(format: "KES %.2f", order.totalAmount))
                    
                    if let address = order.deliveryAddress {
                        InfoRow(label: "Delivery Address", value: address)
                    }
                    
                    InfoRow(label: "Created", value: order.createdAt.formatted())
                    
                    if let deliveredAt = order.deliveredAt {
                        InfoRow(label: "Delivered", value: deliveredAt.formatted())
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                
                // Listing Info
                if isLoading {
                    ProgressView("Loading listing details...")
                } else if let listing = listing {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Produce Details")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        InfoRow(label: "Produce Type", value: listing.produceType)
                        InfoRow(label: "Description", value: listing.description)
                        
                        if let firstPhoto = listing.photoUrls.first,
                           let url = URL(string: firstPhoto) {
                            AsyncImage(url: url) { image in
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Rectangle()
                                    .fill(Color.gray.opacity(0.3))
                            }
                            .frame(height: 200)
                            .cornerRadius(12)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }
            }
            .padding()
        }
        .navigationTitle("Order Details")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadListing()
        }
    }
    
    private func loadListing() async {
        isLoading = true
        do {
            listing = try await SupabaseManager.shared.fetchListing(id: order.listingId)
        } catch {
            print("Failed to load listing: \(error)")
        }
        isLoading = false
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.body)
        }
    }
}
