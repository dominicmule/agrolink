# Paystack M-Pesa Integration - Quick Start

## 🚀 Quick Setup (5 Minutes)

### 1. Get Paystack Keys (2 min)

1. Go to https://paystack.com and sign up
2. Navigate to **Settings > API Keys**
3. Copy your keys:
   - **Public Key**: `pk_test_xxxxx`
   - **Secret Key**: `sk_test_xxxxx`

### 2. Configure iOS App (1 min)

Add to your `SupabaseConfig.plist`:

```xml
<key>paystackPublicKey</key>
<string>pk_test_your_actual_key_here</string>
```

### 3. Deploy Edge Functions (2 min)

```bash
# Set secret key
supabase secrets set PAYSTACK_SECRET_KEY=sk_test_your_secret_key

# Deploy functions
supabase functions deploy initialize-payment
supabase functions deploy verify-payment
supabase functions deploy paystack-webhook
```

### 4. Create Database Table (30 sec)

Run `supabase/create_orders_table.sql` in Supabase SQL Editor.

### 5. Configure Webhook (30 sec)

1. Go to Paystack Dashboard > **Settings > Webhooks**
2. Add webhook URL: `https://YOUR_PROJECT.supabase.co/functions/v1/paystack-webhook`
3. Select events: `charge.success`, `charge.failed`

## ✅ Done! Test It

1. Build and run the app
2. Browse listings as retailer
3. Tap "Buy Now" on a verified listing
4. Enter M-Pesa number and quantity
5. Complete payment

## 📱 How It Works

```
Retailer → Buy Now → Enter Details → M-Pesa Payment → Order Confirmed
                                                            ↓
                                    You Pick & Deliver → Pay Farmer
```

## 🔑 Key Files Created

### iOS App
- `Order.swift` - Order data model
- `CheckoutFeature.swift` - Checkout logic
- `CheckoutView.swift` - Checkout UI
- `MyOrdersView.swift` - Order tracking
- `PaystackManager.swift` - Payment helper

### Supabase
- `initialize-payment/index.ts` - Start payment
- `verify-payment/index.ts` - Verify payment
- `paystack-webhook/index.ts` - Handle webhooks
- `create_orders_table.sql` - Database setup

## 💰 Payment Flow

1. **Retailer pays** → Money to your Paystack account
2. **You deliver** → Update order status
3. **Pay farmer** → Transfer via Paystack (implement later)

## 🧪 Testing

Use test keys (`pk_test_` and `sk_test_`) - no real money charged.

## 🆘 Troubleshooting

**Payment fails?**
- Check secret key is set: `supabase secrets list`
- Check function logs: `supabase functions logs initialize-payment`

**Order not created?**
- Verify database table exists
- Check RLS policies allow insert

**Webhook not working?**
- Verify URL is correct
- Test in Paystack dashboard

## 📚 Full Documentation

See `PAYSTACK_INTEGRATION_GUIDE.md` for complete details.

## 🎯 Next Steps

1. ✅ Test with small amounts
2. ✅ Enable M-Pesa on Paystack account
3. ✅ Switch to live keys for production
4. 🔄 Implement farmer payment automation
5. 🔄 Add SMS notifications

---

**Questions?** Check the full guide or Paystack docs.
