//
//  CheckoutView.swift
//  agrolink
//
//  Created by Kiro on 16/11/2025.
//

import SwiftUI
import ComposableArchitecture
import SafariServices

struct CheckoutView: View {
    let store: StoreOf<CheckoutFeature>
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            NavigationView {
                Form {
                    // Listing Details
                    Section("Produce Details") {
                        HStack {
                            Text("Produce")
                            Spacer()
                            Text(viewStore.listing.produceType)
                                .foregroundColor(.secondary)
                        }
                        
                        HStack {
                            Text("Price per kg")
                            Spacer()
                            Text("KES \(viewStore.listing.pricePerKg, specifier: "%.2f")")
                                .foregroundColor(.secondary)
                        }
                        
                        HStack {
                            Text("Available")
                            Spacer()
                            Text("\(viewStore.listing.quantity, specifier: "%.1f") kg")
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    // Order Details
                    Section("Order Details") {
                        HStack {
                            Text("Quantity (kg)")
                            Spacer()
                            TextField("0", text: viewStore.binding(
                                get: \.quantity,
                                send: CheckoutFeature.Action.quantityChanged
                            ))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        }
                        
                        TextField("Delivery Address (Optional)", text: viewStore.binding(
                            get: \.deliveryAddress,
                            send: CheckoutFeature.Action.deliveryAddressChanged
                        ))
                        
                        HStack {
                            Text("Total Amount")
                                .fontWeight(.semibold)
                            Spacer()
                            Text("KES \(viewStore.totalAmount, specifier: "%.2f")")
                                .fontWeight(.bold)
                                .foregroundColor(.green)
                        }
                    }
                    
                    // Payment Details
                    Section("Payment Details") {
                        TextField("M-Pesa Number", text: viewStore.binding(
                            get: \.mpesaNumber,
                            send: CheckoutFeature.Action.mpesaNumberChanged
                        ))
                        .keyboardType(.phonePad)
                        
                        Text("Enter your M-Pesa number to receive payment prompt")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    // Error Message
                    if let errorMessage = viewStore.errorMessage {
                        Section {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.red)
                                Text(errorMessage)
                                    .foregroundColor(.red)
                                    .font(.caption)
                            }
                        }
                    }
                    
                    // Proceed Button
                    Section {
                        Button(action: {
                            viewStore.send(.proceedToPaymentTapped)
                        }) {
                            HStack {
                                Spacer()
                                if viewStore.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle())
                                } else {
                                    Text("Proceed to Payment")
                                        .fontWeight(.semibold)
                                }
                                Spacer()
                            }
                        }
                        .disabled(!viewStore.isValid || viewStore.isLoading)
                    }
                }
                .navigationTitle("Checkout")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") {
                            dismiss()
                        }
                    }
                }
                .sheet(isPresented: viewStore.binding(
                    get: \.showPaymentSheet,
                    send: { _ in .paymentCompleted }
                )) {
                    if let urlString = viewStore.paymentUrl,
                       let url = URL(string: urlString) {
                        SafariView(url: url)
                    }
                }
            }
        }
    }
}

// Safari View for payment
struct SafariView: UIViewControllerRepresentable {
    let url: URL
    
    func makeUIViewController(context: Context) -> SFSafariViewController {
        let config = SFSafariViewController.Configuration()
        config.entersReaderIfAvailable = false
        return SFSafariViewController(url: url, configuration: config)
    }
    
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
