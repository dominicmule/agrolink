//
//  CheckoutFeature.swift
//  agrolink
//
//  Created by Kiro on 16/11/2025.
//

import Foundation
import ComposableArchitecture

@Reducer
struct CheckoutFeature {
    struct State: Equatable {
        let listing: ProduceListing
        let retailerId: UUID
        var quantity: String = ""
        var deliveryAddress: String = ""
        var mpesaNumber: String = ""
        var isLoading: Bool = false
        var errorMessage: String?
        var order: Order?
        var paymentUrl: String?
        var showPaymentSheet: Bool = false
        var paymentSuccessful: Bool = false
        var isVerifyingPayment: Bool = false
        
        var totalAmount: Double {
            guard let qty = Double(quantity) else { return 0 }
            return qty * listing.pricePerKg
        }
        
        var isValid: Bool {
            guard let qty = Double(quantity) else { return false }
            return qty > 0 && qty <= listing.quantity && !mpesaNumber.isEmpty
        }
    }
    
    enum Action {
        case quantityChanged(String)
        case deliveryAddressChanged(String)
        case mpesaNumberChanged(String)
        case proceedToPaymentTapped
        case orderCreated(Order)
        case paymentInitialized(String, String) // URL, reference
        case paymentCompleted
        case verifyPayment(String) // reference
        case paymentVerified(Bool)
        case errorOccurred(String)
        case dismissError
    }
    
    @Dependency(\.supabaseManager) var supabaseManager
    
    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .quantityChanged(value):
                state.quantity = value
                state.errorMessage = nil
                return .none
                
            case let .deliveryAddressChanged(value):
                state.deliveryAddress = value
                return .none
                
            case let .mpesaNumberChanged(value):
                state.mpesaNumber = value
                state.errorMessage = nil
                return .none
                
            case .proceedToPaymentTapped:
                guard state.isValid else {
                    state.errorMessage = "Please fill in all required fields"
                    return .none
                }
                
                guard let quantity = Double(state.quantity) else {
                    state.errorMessage = "Invalid quantity"
                    return .none
                }
                
                guard quantity <= state.listing.quantity else {
                    state.errorMessage = "Quantity exceeds available stock"
                    return .none
                }
                
                // Normalize M-Pesa number
                guard let normalizedPhone = PhoneValidator.normalize(state.mpesaNumber) else {
                    state.errorMessage = "Invalid M-Pesa number format"
                    return .none
                }
                
                state.isLoading = true
                state.errorMessage = nil
                
                return .run { [state] send in
                    do {
                        // Create order
                        let order = Order(
                            id: UUID(),
                            listingId: state.listing.id,
                            retailerId: state.retailerId,
                            farmerId: state.listing.farmerId,
                            quantity: quantity,
                            pricePerKg: state.listing.pricePerKg,
                            totalAmount: state.totalAmount,
                            deliveryAddress: state.deliveryAddress.isEmpty ? nil : state.deliveryAddress,
                            deliveryLocation: nil,
                            status: .pending,
                            paymentStatus: .pending,
                            paymentReference: nil,
                            createdAt: Date(),
                            updatedAt: Date(),
                            deliveredAt: nil,
                            farmerPaidAt: nil
                        )
                        
                        let createdOrder = try await supabaseManager.createOrder(order)
                        await send(.orderCreated(createdOrder))
                        
                        // Initialize payment
                        let paymentResponse = try await supabaseManager.initializePayment(
                            orderId: createdOrder.id,
                            amount: state.totalAmount,
                            phone: normalizedPhone
                        )
                        
                        if paymentResponse.success,
                           let authUrl = paymentResponse.authorizationUrl,
                           let reference = paymentResponse.reference {
                            await send(.paymentInitialized(authUrl, reference))
                        } else {
                            await send(.errorOccurred(paymentResponse.message ?? "Failed to initialize payment"))
                        }
                        
                    } catch {
                        await send(.errorOccurred(error.localizedDescription))
                    }
                }
                
            case let .orderCreated(order):
                state.order = order
                return .none
                
            case let .paymentInitialized(url, reference):
                state.isLoading = false
                state.paymentUrl = url
                state.showPaymentSheet = true
                
                // Update order with payment reference (non-blocking)
                // The webhook will also update this, so if this fails it's okay
                if var order = state.order {
                    order.paymentReference = reference
                    order.paymentStatus = .processing
                    state.order = order // Update local state
                    
                    // Try to update in background, but don't block the payment flow
                    return .run { send in
                        do {
                            _ = try await supabaseManager.updateOrder(order)
                            print("✅ Order updated with payment reference")
                        } catch {
                            print("⚠️ Failed to update order with payment reference: \(error)")
                            print("⚠️ This is okay - webhook will update it")
                        }
                    }
                }
                return .none
                
            case .paymentCompleted:
                state.showPaymentSheet = false
                state.isVerifyingPayment = true
                
                // Verify payment
                if let order = state.order, let reference = order.paymentReference {
                    return .send(.verifyPayment(reference))
                }
                return .none
                
            case let .verifyPayment(reference):
                return .run { send in
                    do {
                        // Wait a moment for payment to process
                        try await Task.sleep(for: .seconds(2))
                        
                        let verificationResponse = try await supabaseManager.verifyPayment(reference: reference)
                        await send(.paymentVerified(verificationResponse.success && verificationResponse.status == "success"))
                    } catch {
                        await send(.errorOccurred("Payment verification failed: \(error.localizedDescription)"))
                    }
                }
                
            case let .paymentVerified(success):
                state.isVerifyingPayment = false
                
                if success {
                    state.paymentSuccessful = true
                    
                    // Update order status
                    if var order = state.order {
                        order.paymentStatus = .completed
                        order.status = .confirmed
                        state.order = order
                        
                        return .run { send in
                            do {
                                _ = try await supabaseManager.updateOrder(order)
                                print("✅ Order status updated to confirmed")
                            } catch {
                                print("⚠️ Failed to update order status: \(error)")
                                print("⚠️ Webhook will update it")
                            }
                        }
                    }
                } else {
                    state.errorMessage = "Payment verification failed. Please contact support."
                }
                return .none
                
            case let .errorOccurred(message):
                state.isLoading = false
                state.errorMessage = message
                return .none
                
            case .dismissError:
                state.errorMessage = nil
                return .none
            }
        }
    }
}
