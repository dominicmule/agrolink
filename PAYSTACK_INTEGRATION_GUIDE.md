# Paystack M-Pesa Integration Guide

This guide walks you through integrating Paystack payment processing with M-Pesa for your Agrolink marketplace.

## Overview

The payment flow works as follows:
1. **Retailer** browses listings and selects produce to buy
2. **Retailer** enters quantity and M-Pesa number at checkout
3. **System** creates an order and initializes Paystack payment
4. **Retailer** completes M-Pesa payment via Paystack
5. **System** verifies payment and confirms order
6. **You** pick produce from farmer, deliver to retailer
7. **System** facilitates payment to farmer

## Setup Instructions

### 1. Paystack Account Setup

1. **Create Paystack Account**
   - Go to https://paystack.com
   - Sign up for a business account
   - Complete KYC verification

2. **Get API Keys**
   - Navigate to Settings > API Keys & Webhooks
   - Copy your **Public Key** (starts with `pk_test_` or `pk_live_`)
   - Copy your **Secret Key** (starts with `sk_test_` or `sk_live_`)
   - **IMPORTANT**: Never commit secret keys to version control!

3. **Enable M-Pesa**
   - Contact Paystack support to enable M-Pesa for your account
   - Provide your business details and M-Pesa merchant information
   - Wait for approval (usually 1-3 business days)

### 2. Configure iOS App

1. **Update SupabaseConfig.plist**
   ```xml
   <key>paystackPublicKey</key>
   <string>pk_test_your_actual_public_key</string>
   ```

2. **Add SafariServices Framework**
   - The app uses `SFSafariViewController` for payment
   - Already imported in `CheckoutView.swift`

### 3. Setup Supabase Edge Functions

1. **Install Supabase CLI** (if not already installed)
   ```bash
   npm install -g supabase
   ```

2. **Login to Supabase**
   ```bash
   supabase login
   ```

3. **Link to Your Project**
   ```bash
   supabase link --project-ref your-project-ref
   ```

4. **Set Environment Variables**
   ```bash
   # Set Paystack secret key
   supabase secrets set PAYSTACK_SECRET_KEY=sk_test_your_secret_key
   ```

5. **Deploy Edge Functions**
   ```bash
   # Deploy all payment functions
   supabase functions deploy initialize-payment
   supabase functions deploy verify-payment
   supabase functions deploy paystack-webhook
   ```

### 4. Create Database Tables

1. **Run SQL Migration**
   - Open Supabase Dashboard > SQL Editor
   - Copy contents of `supabase/create_orders_table.sql`
   - Execute the SQL script
   - This creates the `orders` table with proper RLS policies

### 5. Configure Paystack Webhooks

1. **Get Webhook URL**
   - Your webhook URL: `https://your-project-ref.supabase.co/functions/v1/paystack-webhook`

2. **Add Webhook in Paystack Dashboard**
   - Go to Settings > API Keys & Webhooks
   - Click "Add Webhook"
   - Enter your webhook URL
   - Select events to listen for:
     - `charge.success`
     - `charge.failed`
     - `transfer.success`
   - Save webhook

3. **Test Webhook**
   - Paystack provides a webhook testing tool
   - Send test events to verify your endpoint works

## Usage in App

### For Retailers (Buying Produce)

1. **Browse Listings**
   - View verified produce listings in marketplace
   - Filter by produce type, price, location

2. **Checkout**
   - Tap "Buy Now" on a listing
   - Enter desired quantity
   - Enter M-Pesa number (format: 0712345678 or +254712345678)
   - Optionally add delivery address
   - Review total amount
   - Tap "Proceed to Payment"

3. **Complete Payment**
   - Safari opens with Paystack payment page
   - Select M-Pesa as payment method
   - Enter M-Pesa PIN when prompted on phone
   - Wait for confirmation

4. **Track Order**
   - View order status in "My Orders"
   - Statuses: Pending → Confirmed → Picked Up → In Transit → Delivered

### For Farmers (Receiving Orders)

1. **View Orders**
   - Check "My Orders" section
   - See orders for your produce

2. **Prepare Produce**
   - When order is confirmed, prepare the quantity
   - Wait for pickup

3. **Receive Payment**
   - Payment sent to your M-Pesa after delivery confirmation
   - Check `mpesa_number` in your profile settings

## Testing

### Test Mode

1. **Use Test Keys**
   - Use `pk_test_` and `sk_test_` keys for testing
   - No real money is charged

2. **Test M-Pesa Numbers**
   - Paystack provides test numbers for M-Pesa
   - Check Paystack documentation for test credentials

3. **Test Payment Flow**
   ```
   1. Create test listing as farmer
   2. Switch to retailer account
   3. Attempt to buy produce
   4. Use test M-Pesa number
   5. Complete payment flow
   6. Verify order status updates
   ```

### Production Mode

1. **Switch to Live Keys**
   - Update `paystackPublicKey` in SupabaseConfig.plist
   - Update `PAYSTACK_SECRET_KEY` in Supabase secrets
   ```bash
   supabase secrets set PAYSTACK_SECRET_KEY=sk_live_your_live_key
   ```

2. **Test with Small Amount**
   - Create real listing with small quantity
   - Complete actual purchase
   - Verify money flow

## Payment Flow Details

### Order Lifecycle

```
1. PENDING (payment_status: pending)
   ↓ Retailer initiates payment
   
2. PROCESSING (payment_status: processing)
   ↓ Payment completed
   
3. CONFIRMED (payment_status: completed, status: confirmed)
   ↓ You pick up from farmer
   
4. PICKED_UP (status: picked_up)
   ↓ In transit to retailer
   
5. IN_TRANSIT (status: in_transit)
   ↓ Delivered to retailer
   
6. DELIVERED (status: delivered, delivered_at: timestamp)
   ↓ Payment sent to farmer
   
7. COMPLETED (farmer_paid_at: timestamp)
```

### Money Flow

1. **Retailer Payment**
   - Retailer pays via M-Pesa
   - Money goes to your Paystack account
   - Order marked as `payment_status: completed`

2. **Platform Fee** (Optional)
   - Deduct your commission (e.g., 10%)
   - Implement in edge function if needed

3. **Farmer Payment**
   - After delivery confirmation
   - Transfer to farmer's M-Pesa
   - Use Paystack Transfer API
   - Mark `farmer_paid_at` timestamp

## Security Considerations

1. **Never Expose Secret Keys**
   - Keep `PAYSTACK_SECRET_KEY` in Supabase secrets only
   - Never commit to git
   - Never use in client-side code

2. **Verify Webhook Signatures**
   - Already implemented in `paystack-webhook` function
   - Prevents unauthorized webhook calls

3. **Use RLS Policies**
   - Orders table has proper RLS policies
   - Users can only see their own orders

4. **Validate Amounts**
   - Server-side validation in edge functions
   - Prevent amount manipulation

## Troubleshooting

### Payment Initialization Fails

- Check Paystack secret key is set correctly
- Verify M-Pesa is enabled on your account
- Check edge function logs: `supabase functions logs initialize-payment`

### Payment Verification Fails

- Check payment reference is correct
- Verify webhook is configured
- Check edge function logs: `supabase functions logs verify-payment`

### Webhook Not Receiving Events

- Verify webhook URL is correct
- Check webhook is active in Paystack dashboard
- Test webhook using Paystack's test tool
- Check edge function logs: `supabase functions logs paystack-webhook`

### Order Not Updating

- Check RLS policies allow the operation
- Verify user authentication
- Check Supabase logs for errors

## Additional Features to Implement

### 1. Farmer Payment Automation

Create edge function to automatically pay farmers after delivery:

```typescript
// supabase/functions/pay-farmer/index.ts
// Trigger when order status changes to 'delivered'
```

### 2. Refund Handling

Implement refund logic for cancelled orders:

```typescript
// supabase/functions/process-refund/index.ts
```

### 3. Payment Notifications

Send SMS/push notifications for payment events:
- Payment received
- Payment failed
- Farmer paid

### 4. Transaction History

Add transaction tracking table:
```sql
CREATE TABLE transactions (
    id UUID PRIMARY KEY,
    order_id UUID REFERENCES orders(id),
    type TEXT, -- 'payment', 'refund', 'farmer_payout'
    amount DECIMAL(10, 2),
    status TEXT,
    reference TEXT,
    created_at TIMESTAMPTZ
);
```

## Support

- **Paystack Docs**: https://paystack.com/docs
- **Supabase Docs**: https://supabase.com/docs
- **M-Pesa Integration**: https://paystack.com/docs/payments/payment-channels/#mobile-money

## Cost Considerations

### Paystack Fees (Kenya)

- **M-Pesa**: 1.5% + KES 25 per transaction
- **Minimum**: KES 25
- **Maximum**: No cap

### Example Calculation

For a KES 1,000 order:
- Transaction fee: (1,000 × 1.5%) + 25 = KES 40
- You receive: KES 960
- Farmer gets: KES 960 - your commission

## Next Steps

1. ✅ Complete Paystack account setup
2. ✅ Deploy edge functions
3. ✅ Run database migration
4. ✅ Configure webhooks
5. ✅ Test payment flow
6. ✅ Go live with real transactions
7. 🔄 Monitor and optimize

---

**Ready to accept payments!** 🎉
