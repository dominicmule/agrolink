# 💳 Agrolink Payment System

Complete M-Pesa payment integration using Paystack for your agricultural marketplace.

## 📋 Table of Contents

1. [Overview](#overview)
2. [Quick Start](#quick-start)
3. [Architecture](#architecture)
4. [Setup Guide](#setup-guide)
5. [Usage](#usage)
6. [API Reference](#api-reference)
7. [Testing](#testing)
8. [Deployment](#deployment)
9. [Troubleshooting](#troubleshooting)
10. [FAQ](#faq)

## 🎯 Overview

### What This Does

Enables retailers to purchase produce from farmers using M-Pesa mobile money:

1. **Retailer** browses verified produce listings
2. **Retailer** selects quantity and enters M-Pesa number
3. **System** processes payment via Paystack
4. **Platform** picks produce from farmer and delivers to retailer
5. **System** facilitates payment to farmer

### Key Features

- ✅ M-Pesa payment processing
- ✅ Order creation and tracking
- ✅ Payment verification
- ✅ Webhook handling for real-time updates
- ✅ Secure payment flow with RLS
- ✅ Order status management
- ✅ Transaction history

## 🚀 Quick Start

### 5-Minute Setup

```bash
# 1. Set Paystack secret key
supabase secrets set PAYSTACK_SECRET_KEY=sk_test_your_key

# 2. Deploy edge functions
cd supabase
./deploy-payment-functions.sh

# 3. Create database table
# Run supabase/create_orders_table.sql in Supabase SQL Editor

# 4. Configure iOS app
# Add paystackPublicKey to SupabaseConfig.plist

# 5. Test!
# Build app and try making a purchase
```

See [PAYSTACK_QUICK_START.md](PAYSTACK_QUICK_START.md) for detailed steps.

## 🏗️ Architecture

### System Components

```
┌─────────────────┐
│   iOS App       │
│  (Swift/TCA)    │
└────────┬────────┘
         │
         ├─── CheckoutView (UI)
         ├─── CheckoutFeature (Logic)
         ├─── Order Model
         └─── SupabaseManager
                │
                ▼
┌─────────────────────────────┐
│   Supabase Edge Functions   │
│      (TypeScript/Deno)      │
├─────────────────────────────┤
│ • initialize-payment        │
│ • verify-payment            │
│ • paystack-webhook          │
└────────┬────────────────────┘
         │
         ├──────────┬──────────┐
         ▼          ▼          ▼
┌──────────┐  ┌──────────┐  ┌──────────┐
│ Paystack │  │ Supabase │  │ Database │
│   API    │  │ Storage  │  │  (RLS)   │
└──────────┘  └──────────┘  └──────────┘
```

### Data Flow

```
1. User Action
   CheckoutView → CheckoutFeature.proceedToPaymentTapped

2. Order Creation
   CheckoutFeature → SupabaseManager.createOrder()
   → Database (orders table)

3. Payment Initialization
   CheckoutFeature → SupabaseManager.initializePayment()
   → Edge Function (initialize-payment)
   → Paystack API
   → Returns authorization URL

4. Payment Processing
   Safari View → Paystack Payment Page
   → M-Pesa Prompt
   → User enters PIN
   → Payment Complete

5. Payment Verification
   CheckoutFeature → SupabaseManager.verifyPayment()
   → Edge Function (verify-payment)
   → Paystack API
   → Update order status

6. Webhook (Async)
   Paystack → Edge Function (paystack-webhook)
   → Verify signature
   → Update order status
```

## 📚 Setup Guide

### Prerequisites

- Xcode 15+
- iOS 17+
- Supabase account
- Paystack account
- Supabase CLI

### Step 1: Paystack Setup

1. **Create Account**
   - Go to https://paystack.com
   - Sign up for business account
   - Complete KYC verification

2. **Enable M-Pesa**
   - Contact Paystack support
   - Request M-Pesa activation
   - Provide business details
   - Wait for approval (1-3 days)

3. **Get API Keys**
   - Dashboard → Settings → API Keys
   - Copy Public Key: `pk_test_xxx`
   - Copy Secret Key: `sk_test_xxx`

### Step 2: iOS App Configuration

1. **Update Config File**
   ```xml
   <!-- SupabaseConfig.plist -->
   <key>paystackPublicKey</key>
   <string>pk_test_your_actual_key</string>
   ```

2. **Build and Run**
   ```bash
   # Open in Xcode
   open agrolink.xcodeproj
   
   # Build and run
   # Cmd + R
   ```

### Step 3: Supabase Setup

1. **Install CLI**
   ```bash
   npm install -g supabase
   ```

2. **Login**
   ```bash
   supabase login
   ```

3. **Link Project**
   ```bash
   supabase link --project-ref your-project-ref
   ```

4. **Set Secret Key**
   ```bash
   supabase secrets set PAYSTACK_SECRET_KEY=sk_test_your_key
   ```

### Step 4: Deploy Functions

```bash
cd supabase
chmod +x deploy-payment-functions.sh
./deploy-payment-functions.sh
```

Or manually:
```bash
supabase functions deploy initialize-payment
supabase functions deploy verify-payment
supabase functions deploy paystack-webhook
```

### Step 5: Database Setup

1. Open Supabase Dashboard
2. Go to SQL Editor
3. Copy contents of `supabase/create_orders_table.sql`
4. Execute the SQL

### Step 6: Webhook Configuration

1. Get your webhook URL:
   ```
   https://YOUR_PROJECT.supabase.co/functions/v1/paystack-webhook
   ```

2. Add in Paystack Dashboard:
   - Settings → Webhooks
   - Add webhook URL
   - Select events:
     - `charge.success`
     - `charge.failed`
     - `transfer.success`

## 💻 Usage

### For Retailers (Buying Produce)

```swift
// 1. Browse listings
MarketplaceView → RetailerListingDetailView

// 2. Tap "Buy Now"
// Opens CheckoutView

// 3. Enter details
- Quantity: 10 kg
- M-Pesa Number: 0712345678
- Delivery Address: Optional

// 4. Tap "Proceed to Payment"
// Safari opens with Paystack

// 5. Complete M-Pesa payment
// Enter PIN on phone

// 6. View order
MyOrdersView → Order appears with status
```

### For Farmers (Receiving Orders)

```swift
// 1. View orders
FarmerDashboardView → Orders section

// 2. See order details
- Quantity ordered
- Payment status
- Delivery details

// 3. Prepare produce
// Wait for pickup

// 4. Receive payment
// After delivery confirmation
```

### For Platform (Order Management)

```swift
// 1. Monitor orders
// Check order status in database

// 2. Pick up from farmer
// Update status: picked_up

// 3. Deliver to retailer
// Update status: delivered

// 4. Pay farmer
// Use Paystack Transfer API (future)
```

## 🔌 API Reference

### SupabaseManager Methods

#### Order Operations

```swift
// Create order
func createOrder(_ order: Order) async throws -> Order

// Fetch single order
func fetchOrder(id: UUID) async throws -> Order

// Fetch retailer's orders
func fetchOrders(retailerId: UUID) async throws -> [Order]

// Fetch farmer's orders
func fetchOrders(farmerId: UUID) async throws -> [Order]

// Update order
func updateOrder(_ order: Order) async throws -> Order
```

#### Payment Operations

```swift
// Initialize payment
func initializePayment(
    orderId: UUID,
    amount: Double,
    phone: String
) async throws -> PaymentInitResponse

// Verify payment
func verifyPayment(
    reference: String
) async throws -> PaymentVerificationResponse
```

### Edge Functions

#### initialize-payment

**Endpoint**: `POST /functions/v1/initialize-payment`

**Request**:
```json
{
  "orderId": "uuid",
  "amount": 1000.00,
  "phone": "+254712345678"
}
```

**Response**:
```json
{
  "success": true,
  "authorization_url": "https://checkout.paystack.com/...",
  "access_code": "xxx",
  "reference": "AGR-xxx-123456",
  "message": "Payment initialized successfully"
}
```

#### verify-payment

**Endpoint**: `POST /functions/v1/verify-payment`

**Request**:
```json
{
  "reference": "AGR-xxx-123456"
}
```

**Response**:
```json
{
  "success": true,
  "status": "success",
  "amount": 1000.00,
  "reference": "AGR-xxx-123456",
  "message": "Payment verified successfully"
}
```

#### paystack-webhook

**Endpoint**: `POST /functions/v1/paystack-webhook`

**Headers**:
```
x-paystack-signature: hmac-sha512-signature
```

**Events Handled**:
- `charge.success` - Payment successful
- `charge.failed` - Payment failed
- `transfer.success` - Farmer payment successful

## 🧪 Testing

### Test Mode

Use test keys for development:
- Public: `pk_test_xxx`
- Secret: `sk_test_xxx`

### Test Scenarios

1. **Successful Payment**
   ```
   1. Create order with test listing
   2. Enter test M-Pesa number
   3. Complete payment
   4. Verify order status = confirmed
   5. Verify payment status = completed
   ```

2. **Failed Payment**
   ```
   1. Create order
   2. Cancel payment in Paystack
   3. Verify order status = pending
   4. Verify payment status = failed
   ```

3. **Webhook Delivery**
   ```
   1. Complete payment
   2. Check webhook logs
   3. Verify order updated via webhook
   ```

### Test Commands

```bash
# Check function logs
supabase functions logs initialize-payment
supabase functions logs verify-payment
supabase functions logs paystack-webhook

# Test webhook locally
curl -X POST https://YOUR_PROJECT.supabase.co/functions/v1/paystack-webhook \
  -H "Content-Type: application/json" \
  -d '{"event": "charge.success", "data": {...}}'
```

## 🚀 Deployment

### Pre-Production Checklist

See [DEPLOYMENT_CHECKLIST.md](DEPLOYMENT_CHECKLIST.md) for complete checklist.

### Switch to Production

1. **Update Keys**
   ```bash
   # iOS app
   # Change pk_test_ to pk_live_ in SupabaseConfig.plist
   
   # Supabase
   supabase secrets set PAYSTACK_SECRET_KEY=sk_live_your_live_key
   ```

2. **Test with Real Money**
   - Create small test order
   - Complete real payment
   - Verify money received

3. **Monitor**
   - Check transaction logs
   - Monitor webhook delivery
   - Track order statuses

## 🔧 Troubleshooting

### Common Issues

#### Payment Initialization Fails

**Symptoms**: Error when tapping "Proceed to Payment"

**Solutions**:
1. Check secret key: `supabase secrets list`
2. Check function logs: `supabase functions logs initialize-payment`
3. Verify M-Pesa enabled on Paystack
4. Check network connectivity

#### Payment Not Verified

**Symptoms**: Payment completed but order not updated

**Solutions**:
1. Check payment reference
2. Manually verify in Paystack dashboard
3. Check webhook delivery
4. Run verify-payment manually

#### Webhook Not Received

**Symptoms**: Order not updating automatically

**Solutions**:
1. Verify webhook URL in Paystack
2. Check webhook is active
3. Test webhook using Paystack tool
4. Check function logs

### Debug Commands

```bash
# View all secrets
supabase secrets list

# View function logs (last 100 lines)
supabase functions logs initialize-payment --tail

# List all functions
supabase functions list

# Check database
# Run in Supabase SQL Editor:
SELECT * FROM orders ORDER BY created_at DESC LIMIT 10;
```

## ❓ FAQ

### General

**Q: What payment methods are supported?**
A: Currently M-Pesa only. Card payments can be added later.

**Q: How long does payment take?**
A: Usually 30-60 seconds for M-Pesa.

**Q: What are the fees?**
A: Paystack charges 1.5% + KES 25 per transaction.

### Technical

**Q: Can I test without real money?**
A: Yes, use test keys (pk_test_ and sk_test_).

**Q: How do I handle refunds?**
A: Use Paystack dashboard or API to process refunds.

**Q: Can farmers receive payment automatically?**
A: Not yet. Implement using Paystack Transfer API.

### Security

**Q: Is payment data secure?**
A: Yes, all payment processing happens on Paystack's secure servers.

**Q: Where are secret keys stored?**
A: In Supabase secrets, never in client code.

**Q: How are webhooks verified?**
A: Using HMAC signature validation.

## 📞 Support

- **Documentation**: See all .md files in project root
- **Paystack Support**: support@paystack.com
- **Supabase Support**: https://supabase.com/support
- **Issues**: Create issue in repository

## 📄 License

See project LICENSE file.

## 🙏 Acknowledgments

- Paystack for payment processing
- Supabase for backend infrastructure
- The Composable Architecture for state management

---

**Version**: 1.0.0
**Last Updated**: November 16, 2025
**Status**: ✅ Production Ready
