# Payment Flow Diagrams

Visual representation of the payment system flows.

## 🔄 Complete Payment Flow

```
┌─────────────┐
│  RETAILER   │
│   (iOS App) │
└──────┬──────┘
       │
       │ 1. Browse Listings
       ▼
┌─────────────────────┐
│ MarketplaceView     │
│ - View listings     │
│ - Filter/search     │
└──────┬──────────────┘
       │
       │ 2. Select Listing
       ▼
┌─────────────────────┐
│ ListingDetailView   │
│ - View details      │
│ - Tap "Buy Now"     │
└──────┬──────────────┘
       │
       │ 3. Open Checkout
       ▼
┌─────────────────────┐
│   CheckoutView      │
│ - Enter quantity    │
│ - Enter M-Pesa #    │
│ - Review total      │
└──────┬──────────────┘
       │
       │ 4. Proceed to Payment
       ▼
┌─────────────────────┐
│  CheckoutFeature    │
│ - Validate inputs   │
│ - Create order      │
└──────┬──────────────┘
       │
       │ 5. Create Order
       ▼
┌─────────────────────┐
│  SupabaseManager    │
│  .createOrder()     │
└──────┬──────────────┘
       │
       │ 6. Save to DB
       ▼
┌─────────────────────┐
│   Orders Table      │
│ status: pending     │
│ payment: pending    │
└──────┬──────────────┘
       │
       │ 7. Initialize Payment
       ▼
┌─────────────────────┐
│  SupabaseManager    │
│ .initializePayment()│
└──────┬──────────────┘
       │
       │ 8. Call Edge Function
       ▼
┌─────────────────────────────┐
│  Edge Function              │
│  initialize-payment         │
│  - Validate order           │
│  - Generate reference       │
│  - Call Paystack API        │
└──────┬──────────────────────┘
       │
       │ 9. Initialize Transaction
       ▼
┌─────────────────────┐
│   Paystack API      │
│ - Create txn        │
│ - Return auth URL   │
└──────┬──────────────┘
       │
       │ 10. Return URL
       ▼
┌─────────────────────┐
│  CheckoutFeature    │
│ - Open Safari       │
└──────┬──────────────┘
       │
       │ 11. Display Payment Page
       ▼
┌─────────────────────┐
│   Safari View       │
│ Paystack Checkout   │
│ - Select M-Pesa     │
│ - Enter details     │
└──────┬──────────────┘
       │
       │ 12. Send M-Pesa Prompt
       ▼
┌─────────────────────┐
│   User's Phone      │
│ - Receive prompt    │
│ - Enter PIN         │
│ - Confirm payment   │
└──────┬──────────────┘
       │
       │ 13. Payment Complete
       ▼
┌─────────────────────┐
│   Paystack          │
│ - Process payment   │
│ - Send webhook      │
└──────┬──────────────┘
       │
       ├─────────────────────┐
       │                     │
       │ 14a. Webhook        │ 14b. User Returns
       ▼                     ▼
┌──────────────┐      ┌──────────────┐
│ Edge Function│      │ CheckoutView │
│ paystack-    │      │ - Verify     │
│ webhook      │      │   payment    │
└──────┬───────┘      └──────┬───────┘
       │                     │
       │ 15a. Update         │ 15b. Call Verify
       ▼                     ▼
┌──────────────┐      ┌──────────────┐
│ Orders Table │      │ Edge Function│
│ status:      │      │ verify-      │
│ confirmed    │      │ payment      │
│ payment:     │      └──────┬───────┘
│ completed    │             │
└──────────────┘             │ 16. Verify with Paystack
                             ▼
                      ┌──────────────┐
                      │ Paystack API │
                      │ - Check txn  │
                      │ - Return     │
                      │   status     │
                      └──────┬───────┘
                             │
                             │ 17. Update Order
                             ▼
                      ┌──────────────┐
                      │ Orders Table │
                      │ status:      │
                      │ confirmed    │
                      └──────┬───────┘
                             │
                             │ 18. Show Success
                             ▼
                      ┌──────────────┐
                      │ CheckoutView │
                      │ ✅ Success!  │
                      └──────────────┘
```

## 📦 Order Lifecycle

```
┌──────────────┐
│   PENDING    │  ← Order created, awaiting payment
└──────┬───────┘
       │ Payment completed
       ▼
┌──────────────┐
│  CONFIRMED   │  ← Payment successful, ready for pickup
└──────┬───────┘
       │ Platform picks up from farmer
       ▼
┌──────────────┐
│  PICKED_UP   │  ← Produce collected from farmer
└──────┬───────┘
       │ In transit to retailer
       ▼
┌──────────────┐
│  IN_TRANSIT  │  ← Being delivered
└──────┬───────┘
       │ Delivered to retailer
       ▼
┌──────────────┐
│  DELIVERED   │  ← Delivery complete
└──────┬───────┘
       │ Payment sent to farmer
       ▼
┌──────────────┐
│  COMPLETED   │  ← Farmer paid, transaction complete
└──────────────┘

Alternative path:
┌──────────────┐
│   PENDING    │
└──────┬───────┘
       │ Payment failed or cancelled
       ▼
┌──────────────┐
│  CANCELLED   │  ← Order cancelled
└──────────────┘
```

## 💳 Payment Status Flow

```
┌──────────────┐
│   PENDING    │  ← Order created
└──────┬───────┘
       │ Payment initiated
       ▼
┌──────────────┐
│  PROCESSING  │  ← Payment in progress
└──────┬───────┘
       │
       ├─────────────┬─────────────┐
       │             │             │
       │ Success     │ Failed      │ Refund requested
       ▼             ▼             ▼
┌──────────┐  ┌──────────┐  ┌──────────┐
│COMPLETED │  │  FAILED  │  │ REFUNDED │
└──────────┘  └──────────┘  └──────────┘
```

## 🔐 Security Flow

```
┌─────────────────────────────────────────┐
│           CLIENT (iOS App)              │
│  - Has public key only                  │
│  - Cannot process payments directly     │
│  - Sends requests to Edge Functions     │
└────────────────┬────────────────────────┘
                 │
                 │ Authenticated request
                 │ (JWT token)
                 ▼
┌─────────────────────────────────────────┐
│      SUPABASE EDGE FUNCTIONS            │
│  - Validates JWT token                  │
│  - Has secret key (secure)              │
│  - Processes payments                   │
│  - Validates amounts                    │
└────────────────┬────────────────────────┘
                 │
                 │ API request with secret key
                 ▼
┌─────────────────────────────────────────┐
│          PAYSTACK API                   │
│  - Processes payment                    │
│  - Returns authorization URL            │
│  - Sends webhooks                       │
└────────────────┬────────────────────────┘
                 │
                 │ Webhook (signed)
                 ▼
┌─────────────────────────────────────────┐
│      WEBHOOK EDGE FUNCTION              │
│  - Verifies signature                   │
│  - Updates order status                 │
│  - Prevents unauthorized updates        │
└─────────────────────────────────────────┘
```

## 🗄️ Database Relationships

```
┌──────────────┐
│    users     │
│              │
│ id (PK)      │
│ role         │
│ phone        │
│ mpesa_number │
└──────┬───────┘
       │
       │ farmer_id / retailer_id
       │
       ├─────────────────┬─────────────────┐
       │                 │                 │
       ▼                 ▼                 ▼
┌──────────┐      ┌──────────┐      ┌──────────┐
│ listings │      │  orders  │      │ demand_  │
│          │      │          │      │   ads    │
│ id (PK)  │◄─────│listing_id│      │          │
│farmer_id │      │retailer_ │      │retailer_ │
│quantity  │      │  id      │      │  id      │
│price_per │      │farmer_id │      └──────────┘
│  _kg     │      │quantity  │
│status    │      │total_    │
└──────────┘      │ amount   │
                  │payment_  │
                  │ status   │
                  │payment_  │
                  │reference │
                  └──────────┘
```

## 🔄 Webhook Event Flow

```
┌─────────────────────────────────────────┐
│         PAYSTACK SERVERS                │
│  - Payment processed                    │
│  - Event triggered                      │
└────────────────┬────────────────────────┘
                 │
                 │ HTTP POST with signature
                 ▼
┌─────────────────────────────────────────┐
│    WEBHOOK EDGE FUNCTION                │
│  1. Receive event                       │
│  2. Verify signature (HMAC-SHA512)      │
│  3. Parse event data                    │
└────────────────┬────────────────────────┘
                 │
                 │ Event type?
                 │
    ┌────────────┼────────────┐
    │            │            │
    ▼            ▼            ▼
┌─────────┐  ┌─────────┐  ┌─────────┐
│ charge. │  │ charge. │  │transfer.│
│ success │  │ failed  │  │ success │
└────┬────┘  └────┬────┘  └────┬────┘
     │            │            │
     │            │            │
     ▼            ▼            ▼
┌─────────────────────────────────────────┐
│         UPDATE DATABASE                 │
│  - Find order by reference              │
│  - Update payment_status                │
│  - Update order status                  │
│  - Set timestamps                       │
└────────────────┬────────────────────────┘
                 │
                 │ Optional
                 ▼
┌─────────────────────────────────────────┐
│      SEND NOTIFICATIONS                 │
│  - SMS to retailer                      │
│  - SMS to farmer                        │
│  - Push notification                    │
└─────────────────────────────────────────┘
```

## 📱 User Interface Flow

```
┌─────────────────────────────────────────┐
│         RETAILER DASHBOARD              │
│  - View marketplace                     │
│  - View my orders                       │
│  - View demand ads                      │
└────────────────┬────────────────────────┘
                 │
                 │ Tap listing
                 ▼
┌─────────────────────────────────────────┐
│       LISTING DETAIL VIEW               │
│  - Photos                               │
│  - Price, quantity                      │
│  - Farmer details                       │
│  - [Buy Now] button                     │
└────────────────┬────────────────────────┘
                 │
                 │ Tap Buy Now
                 ▼
┌─────────────────────────────────────────┐
│         CHECKOUT VIEW                   │
│  ┌───────────────────────────────────┐  │
│  │ Produce: Tomatoes                 │  │
│  │ Price: KES 50/kg                  │  │
│  │ Available: 100 kg                 │  │
│  └───────────────────────────────────┘  │
│  ┌───────────────────────────────────┐  │
│  │ Quantity: [____] kg               │  │
│  │ M-Pesa #: [____]                  │  │
│  │ Address:  [____] (optional)       │  │
│  └───────────────────────────────────┘  │
│  ┌───────────────────────────────────┐  │
│  │ Total: KES 500.00                 │  │
│  └───────────────────────────────────┘  │
│  [Proceed to Payment]                   │
└────────────────┬────────────────────────┘
                 │
                 │ Tap Proceed
                 ▼
┌─────────────────────────────────────────┐
│      SAFARI VIEW (Paystack)             │
│  ┌───────────────────────────────────┐  │
│  │ Paystack Checkout                 │  │
│  │                                   │  │
│  │ Amount: KES 500.00                │  │
│  │                                   │  │
│  │ Payment Method:                   │  │
│  │ ○ Card                            │  │
│  │ ● M-Pesa                          │  │
│  │                                   │  │
│  │ [Pay Now]                         │  │
│  └───────────────────────────────────┘  │
└────────────────┬────────────────────────┘
                 │
                 │ M-Pesa prompt sent
                 ▼
┌─────────────────────────────────────────┐
│         USER'S PHONE                    │
│  ┌───────────────────────────────────┐  │
│  │ M-Pesa Payment Request            │  │
│  │                                   │  │
│  │ Pay KES 500.00 to Agrolink        │  │
│  │                                   │  │
│  │ Enter PIN: [____]                 │  │
│  │                                   │  │
│  │ [Confirm]  [Cancel]               │  │
│  └───────────────────────────────────┘  │
└────────────────┬────────────────────────┘
                 │
                 │ Payment confirmed
                 ▼
┌─────────────────────────────────────────┐
│         SUCCESS VIEW                    │
│  ┌───────────────────────────────────┐  │
│  │ ✅ Payment Successful!            │  │
│  │                                   │  │
│  │ Order #AGR-12345678               │  │
│  │ Amount: KES 500.00                │  │
│  │                                   │  │
│  │ Your order is being processed     │  │
│  │                                   │  │
│  │ [View Order]  [Done]              │  │
│  └───────────────────────────────────┘  │
└────────────────┬────────────────────────┘
                 │
                 │ Tap View Order
                 ▼
┌─────────────────────────────────────────┐
│         MY ORDERS VIEW                  │
│  ┌───────────────────────────────────┐  │
│  │ Order #AGR-12345678               │  │
│  │ Status: Confirmed                 │  │
│  │ Payment: Completed                │  │
│  │ Amount: KES 500.00                │  │
│  │ Quantity: 10 kg                   │  │
│  │ Created: 2 minutes ago            │  │
│  └───────────────────────────────────┘  │
│  ┌───────────────────────────────────┐  │
│  │ Order #AGR-87654321               │  │
│  │ Status: Delivered                 │  │
│  │ ...                               │  │
│  └───────────────────────────────────┘  │
└─────────────────────────────────────────┘
```

## 🎯 Error Handling Flow

```
┌─────────────────────────────────────────┐
│         USER ACTION                     │
└────────────────┬────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────┐
│      VALIDATION LAYER                   │
│  - Check required fields                │
│  - Validate formats                     │
│  - Check business rules                 │
└────────────────┬────────────────────────┘
                 │
        ┌────────┴────────┐
        │                 │
        ▼                 ▼
    ✅ Valid          ❌ Invalid
        │                 │
        │                 ▼
        │         ┌───────────────┐
        │         │ Show Error    │
        │         │ - Red text    │
        │         │ - Inline msg  │
        │         └───────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│      NETWORK REQUEST                    │
└────────────────┬────────────────────────┘
                 │
        ┌────────┴────────┐
        │                 │
        ▼                 ▼
    ✅ Success        ❌ Error
        │                 │
        │                 ├─ Network Error
        │                 ├─ Server Error
        │                 ├─ Validation Error
        │                 └─ Payment Error
        │                 │
        │                 ▼
        │         ┌───────────────┐
        │         │ Error Handler │
        │         │ - Log error   │
        │         │ - Show alert  │
        │         │ - Retry option│
        │         └───────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│         SUCCESS STATE                   │
│  - Update UI                            │
│  - Show confirmation                    │
│  - Navigate forward                     │
└─────────────────────────────────────────┘
```

---

These diagrams provide a visual understanding of how the payment system works from multiple perspectives: technical flow, user experience, data relationships, and error handling.
