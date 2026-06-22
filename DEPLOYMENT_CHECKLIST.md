# Paystack Integration - Deployment Checklist

Use this checklist to ensure everything is properly configured before going live.

## ☑️ Pre-Deployment Checklist

### 1. Paystack Account Setup
- [ ] Created Paystack account at https://paystack.com
- [ ] Completed KYC verification
- [ ] Business details verified
- [ ] M-Pesa enabled on account (contact Paystack support)
- [ ] Test keys obtained (pk_test_xxx, sk_test_xxx)
- [ ] Live keys obtained (pk_live_xxx, sk_live_xxx)

### 2. iOS App Configuration
- [ ] Added `paystackPublicKey` to `SupabaseConfig.plist`
- [ ] Using test key for development: `pk_test_xxx`
- [ ] App builds without errors
- [ ] SafariServices framework available
- [ ] CheckoutView displays correctly
- [ ] MyOrdersView displays correctly

### 3. Supabase Setup
- [ ] Supabase CLI installed: `npm install -g supabase`
- [ ] Logged in to Supabase: `supabase login`
- [ ] Project linked: `supabase link --project-ref YOUR_REF`
- [ ] Secret key set: `supabase secrets set PAYSTACK_SECRET_KEY=sk_test_xxx`
- [ ] Secret verified: `supabase secrets list`

### 4. Database Setup
- [ ] Opened Supabase SQL Editor
- [ ] Ran `supabase/create_orders_table.sql`
- [ ] Verified `orders` table exists
- [ ] Verified RLS policies are active
- [ ] Verified indexes are created
- [ ] Verified triggers are working

### 5. Edge Functions Deployment
- [ ] Deployed initialize-payment: `supabase functions deploy initialize-payment`
- [ ] Deployed verify-payment: `supabase functions deploy verify-payment`
- [ ] Deployed paystack-webhook: `supabase functions deploy paystack-webhook`
- [ ] All functions show as deployed: `supabase functions list`
- [ ] No deployment errors in logs

### 6. Webhook Configuration
- [ ] Got project URL: `supabase projects list`
- [ ] Webhook URL: `https://YOUR_PROJECT.supabase.co/functions/v1/paystack-webhook`
- [ ] Added webhook in Paystack Dashboard
- [ ] Selected events: `charge.success`, `charge.failed`, `transfer.success`
- [ ] Webhook is active
- [ ] Tested webhook using Paystack test tool

## 🧪 Testing Checklist

### Test Mode (Using Test Keys)

#### Order Creation
- [ ] Can browse listings as retailer
- [ ] "Buy Now" button appears on verified listings
- [ ] Checkout form opens correctly
- [ ] Can enter quantity
- [ ] Can enter M-Pesa number
- [ ] Total amount calculates correctly
- [ ] Validation works (empty fields, invalid quantity)

#### Payment Flow
- [ ] "Proceed to Payment" creates order
- [ ] Order appears in database
- [ ] Payment initialization succeeds
- [ ] Safari opens with Paystack page
- [ ] Can select M-Pesa payment method
- [ ] Test payment completes
- [ ] Safari closes after payment
- [ ] Payment verification runs
- [ ] Order status updates to "confirmed"
- [ ] Payment status updates to "completed"

#### Order Tracking
- [ ] Order appears in "My Orders"
- [ ] Order details display correctly
- [ ] Status badges show correct colors
- [ ] Payment reference is visible
- [ ] Listing details load correctly
- [ ] Can refresh order list

#### Edge Cases
- [ ] Payment failure handled gracefully
- [ ] Network errors show proper messages
- [ ] Invalid M-Pesa number rejected
- [ ] Quantity exceeding stock rejected
- [ ] Duplicate orders prevented

### Function Logs
- [ ] Check initialize-payment logs: `supabase functions logs initialize-payment`
- [ ] Check verify-payment logs: `supabase functions logs verify-payment`
- [ ] Check webhook logs: `supabase functions logs paystack-webhook`
- [ ] No errors in logs
- [ ] Successful transactions logged

### Database Verification
- [ ] Orders created in `orders` table
- [ ] Payment references are unique
- [ ] Listing quantity reduced after order
- [ ] Timestamps are correct
- [ ] RLS policies enforced (can't see other users' orders)

## 🚀 Production Deployment

### Switch to Live Keys
- [ ] Updated `paystackPublicKey` in SupabaseConfig.plist to `pk_live_xxx`
- [ ] Updated Supabase secret: `supabase secrets set PAYSTACK_SECRET_KEY=sk_live_xxx`
- [ ] Verified secret updated: `supabase secrets list`
- [ ] Rebuilt iOS app with live key
- [ ] Tested app connects to live Paystack

### Final Testing
- [ ] Created small test order with real money
- [ ] Completed real M-Pesa payment
- [ ] Verified money received in Paystack account
- [ ] Verified order created correctly
- [ ] Verified webhook received
- [ ] Verified order status updated

### Monitoring Setup
- [ ] Set up Paystack email notifications
- [ ] Set up Supabase function alerts
- [ ] Set up database monitoring
- [ ] Document support procedures
- [ ] Train team on order management

## 📊 Post-Deployment Monitoring

### First 24 Hours
- [ ] Monitor all transactions
- [ ] Check function logs regularly
- [ ] Verify webhook events received
- [ ] Check for any errors
- [ ] Verify order statuses update correctly

### First Week
- [ ] Review transaction success rate
- [ ] Check payment failure reasons
- [ ] Monitor customer feedback
- [ ] Verify farmer payments (if implemented)
- [ ] Review Paystack fees

### Ongoing
- [ ] Weekly transaction review
- [ ] Monthly reconciliation with Paystack
- [ ] Monitor function performance
- [ ] Check database growth
- [ ] Review and optimize RLS policies

## 🔧 Troubleshooting Guide

### Payment Initialization Fails
1. Check Paystack secret key: `supabase secrets list`
2. Check function logs: `supabase functions logs initialize-payment`
3. Verify M-Pesa enabled on Paystack account
4. Check order was created in database
5. Verify network connectivity

### Payment Verification Fails
1. Check payment reference is correct
2. Check function logs: `supabase functions logs verify-payment`
3. Verify payment completed in Paystack dashboard
4. Check webhook was received
5. Manually update order if needed

### Webhook Not Working
1. Verify webhook URL is correct
2. Check webhook is active in Paystack
3. Test webhook using Paystack tool
4. Check function logs: `supabase functions logs paystack-webhook`
5. Verify signature validation

### Order Not Created
1. Check RLS policies allow insert
2. Verify user is authenticated
3. Check listing exists and has quantity
4. Review app logs for errors
5. Check database constraints

## 📞 Emergency Contacts

- **Paystack Support**: support@paystack.com
- **Paystack Phone**: +234 1 888 3333
- **Supabase Support**: https://supabase.com/support
- **Your Team Lead**: [Add contact]

## 🎯 Success Metrics

Track these metrics to measure success:

- [ ] Transaction success rate > 95%
- [ ] Average payment time < 2 minutes
- [ ] Webhook delivery rate > 99%
- [ ] Order creation success rate > 98%
- [ ] Customer satisfaction with payment flow

## ✅ Sign-Off

### Development Team
- [ ] All code reviewed
- [ ] All tests passed
- [ ] Documentation complete
- [ ] Signed off by: _________________ Date: _______

### QA Team
- [ ] All test cases passed
- [ ] Edge cases tested
- [ ] Performance acceptable
- [ ] Signed off by: _________________ Date: _______

### Product Owner
- [ ] Requirements met
- [ ] User experience approved
- [ ] Ready for production
- [ ] Signed off by: _________________ Date: _______

---

**Deployment Status**: ⏳ Pending
**Last Updated**: November 16, 2025
**Next Review**: After first production transaction
