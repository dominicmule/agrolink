# Post-Restoration Setup Checklist

Database restoration complete! ✅ Now let's configure the remaining Supabase features.

## 1. Database Extensions ✅ (Already Restored)

The backup should have restored these, but verify in Dashboard → Database → Extensions:

- [x] uuid-ossp (UUID generation)
- [ ] pg_net (if using webhooks - check if enabled)

**Action:** Go to Extensions and verify these are enabled.

---

## 2. Authentication Settings 🔐

### 2.1 Enable Phone Authentication

**Dashboard → Authentication → Providers**

1. Enable **Phone** provider
2. Configure SMS provider (choose one):
   - **Twilio** (recommended)
   - **MessageBird**
   - **Vonage**

**Twilio Setup:**
- Account SID: `[Your Twilio Account SID]`
- Auth Token: `[Your Twilio Auth Token]`
- Phone Number: `[Your Twilio Phone Number]`

### 2.2 Configure JWT Settings

**Dashboard → Authentication → Settings**

```
JWT expiry: 3600 seconds (1 hour)
Refresh token expiry: 2592000 seconds (30 days)
Enable automatic token refresh: ✓
```

### 2.3 Disable Email Confirmations (Phone Auth Only)

**Dashboard → Authentication → Settings**

```
Enable email confirmations: ✗ (disabled)
Enable phone confirmations: ✓ (enabled if using OTP)
```

### 2.4 Update Site URL

**Dashboard → Authentication → URL Configuration**

```
Site URL: https://your-app-domain.com (or localhost for development)
Redirect URLs: Add any custom redirect URLs if needed
```

---

## 3. Edge Functions 🚀

You have 3 payment-related edge functions to deploy:

### 3.1 Link Project to Supabase CLI

```bash
# Get your project reference from Dashboard → Settings → General
supabase link --project-ref YOUR_PROJECT_REF
```

### 3.2 Set Paystack Secret Key

```bash
# Get your Paystack secret key from https://dashboard.paystack.com/#/settings/developers
supabase secrets set PAYSTACK_SECRET_KEY="sk_test_YOUR_KEY_HERE"

# For production, use:
# supabase secrets set PAYSTACK_SECRET_KEY="sk_live_YOUR_KEY_HERE"
```

### 3.3 Deploy Edge Functions

**Option A: Use the deployment script**

```bash
chmod +x supabase/deploy-payment-functions.sh
./supabase/deploy-payment-functions.sh
```

**Option B: Deploy manually**

```bash
# Deploy each function
supabase functions deploy initialize-payment
supabase functions deploy verify-payment
supabase functions deploy paystack-webhook
```

### 3.4 Verify Deployment

```bash
# List deployed functions
supabase functions list

# Check function logs
supabase functions logs initialize-payment
supabase functions logs verify-payment
supabase functions logs paystack-webhook
```

**Expected output:**
```
initialize-payment - deployed
verify-payment - deployed
paystack-webhook - deployed
```

---

## 4. Storage Configuration 📦

### 4.1 Verify Storage Bucket

**Dashboard → Storage → Buckets**

Check if `produce-photos` bucket exists with these settings:
- **Name:** produce-photos
- **Public:** Yes ✓
- **File size limit:** 5242880 bytes (5MB)
- **Allowed MIME types:** image/jpeg, image/png

### 4.2 If Bucket Doesn't Exist, Create It

**Dashboard → Storage → New Bucket**

```
Name: produce-photos
Public: ✓
File size limit: 5 MB
Allowed MIME types: image/jpeg, image/png
```

### 4.3 Verify Storage Policies

**Dashboard → Storage → Policies**

The backup should have restored these policies for `produce-photos`:
- `authenticated_upload_photos` - Users can upload
- `users_update_own_photos` - Users can update their photos
- `users_delete_own_photos` - Users can delete their photos
- `public_read_photos` - Public read access

If missing, they'll be created by the database triggers.

---

## 5. Realtime Settings 📡

Your app uses Realtime for live updates. Configure in **Dashboard → Database → Replication**

### 5.1 Enable Realtime for Tables

Enable publication for these tables:
- [x] **listings** (for live marketplace updates)
- [x] **demand_ads** (for live demand ad updates)
- [ ] **orders** (if you want live order updates)
- [ ] **verifications** (if you want live verification updates)

**How to enable:**
1. Go to Database → Replication
2. Find each table
3. Toggle "Enable Realtime" on

### 5.2 Verify Realtime is Working

In your iOS app, the SupabaseManager uses Realtime for:
- Live listing updates in marketplace
- Live demand ad updates
- Real-time order status changes

Test by:
1. Opening app on two devices
2. Creating a listing on one device
3. Verifying it appears on the other device

---

## 6. API Keys 🔑

### 6.1 Get New Project Credentials

**Dashboard → Settings → API**

Copy these values:
- **Project URL:** `https://[PROJECT-REF].supabase.co`
- **Anon/Public Key:** `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...`
- **Service Role Key:** `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...` (keep secret!)

### 6.2 Update iOS App Configuration

Edit `agrolink/SupabaseConfig.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>SUPABASE_URL</key>
    <string>https://YOUR_NEW_PROJECT_REF.supabase.co</string>
    <key>SUPABASE_ANON_KEY</key>
    <string>YOUR_NEW_ANON_KEY_HERE</string>
</dict>
</plist>
```

### 6.3 Update Paystack Webhook URL

**Paystack Dashboard → Settings → Webhooks**

1. Add new webhook URL:
   ```
   https://YOUR_PROJECT_REF.supabase.co/functions/v1/paystack-webhook
   ```

2. Select events:
   - [x] charge.success
   - [x] charge.failed
   - [ ] transfer.success (optional)

3. Save webhook

4. Copy the webhook secret and store it securely (you may need it for verification)

---

## 7. Database Settings ⚙️

### 7.1 Connection Pooling

**Dashboard → Settings → Database**

Verify these settings:
- **Connection pooling mode:** Transaction (default)
- **Pool size:** 15 (default, adjust based on load)

### 7.2 Enable Statement Timeout (Optional)

To prevent long-running queries:

```sql
-- Run in SQL Editor
ALTER DATABASE postgres SET statement_timeout = '30s';
```

### 7.3 Enable Row Level Security Logging (Development Only)

For debugging RLS issues:

```sql
-- Run in SQL Editor (development only!)
ALTER DATABASE postgres SET log_statement = 'all';
```

**⚠️ Disable in production** - generates too many logs.

---

## 8. Read Replicas (Optional - Paid Feature)

Read Replicas are only available on Pro plan and above.

**Dashboard → Settings → Infrastructure → Read Replicas**

If you had read replicas in the old project:
1. Create new read replica in same region
2. Update connection strings in your app if you were using them

**Note:** Your current app doesn't appear to use read replicas, so you can skip this.

---

## 9. Testing Checklist ✅

### 9.1 Test Authentication

```bash
# Test signup
curl -X POST 'https://YOUR_PROJECT_REF.supabase.co/auth/v1/signup' \
  -H "apikey: YOUR_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "phone": "+254712345678",
    "password": "test123456",
    "data": {
      "first_name": "Test",
      "last_name": "User",
      "role": "farmer"
    }
  }'
```

### 9.2 Test Edge Functions

```bash
# Test initialize-payment
curl -X POST 'https://YOUR_PROJECT_REF.supabase.co/functions/v1/initialize-payment' \
  -H "Authorization: Bearer YOUR_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "amount": 1000,
    "email": "test@example.com",
    "orderId": "test-order-123"
  }'
```

### 9.3 Test Storage Upload

```bash
# Test file upload
curl -X POST 'https://YOUR_PROJECT_REF.supabase.co/storage/v1/object/produce-photos/test.jpg' \
  -H "Authorization: Bearer YOUR_ANON_KEY" \
  -H "Content-Type: image/jpeg" \
  --data-binary '@/path/to/test-image.jpg'
```

### 9.4 Test iOS App

1. **Build and run app**
   ```bash
   # Open Xcode project
   open agrolink.xcodeproj
   ```

2. **Test user flows:**
   - [ ] Sign up with phone number
   - [ ] Sign in with existing account
   - [ ] Create listing (farmer)
   - [ ] View marketplace (retailer)
   - [ ] Create demand ad (retailer)
   - [ ] Verify listing (verifier)
   - [ ] Make test payment
   - [ ] View orders

3. **Check logs:**
   - Xcode console for app logs
   - Supabase Dashboard → Logs for backend logs
   - `supabase functions logs` for edge function logs

---

## 10. Monitoring & Alerts 📊

### 10.1 Enable Email Alerts

**Dashboard → Settings → Notifications**

Enable alerts for:
- [ ] High database CPU usage
- [ ] High database memory usage
- [ ] Edge function errors
- [ ] Storage quota warnings

### 10.2 Set Up Log Drains (Optional)

**Dashboard → Settings → Integrations**

Connect to external logging services:
- Datadog
- Logflare
- Custom webhook

---

## 11. Security Checklist 🔒

### 11.1 Verify RLS Policies

**Dashboard → Authentication → Policies**

Check that all tables have RLS enabled:
- [x] users
- [x] listings
- [x] verifications
- [x] demand_ads
- [x] orders

### 11.2 Review API Keys

- [ ] Anon key is used in iOS app (safe to expose)
- [ ] Service role key is NOT in iOS app (keep secret!)
- [ ] Service role key is only in edge functions (server-side)

### 11.3 Enable Database Backups

**Dashboard → Settings → Database → Backups**

- [ ] Daily backups enabled (automatic on paid plans)
- [ ] Point-in-time recovery enabled (Pro plan+)

---

## 12. Performance Optimization 🚀

### 12.1 Verify Indexes

Run in SQL Editor to check indexes:

```sql
-- Check indexes on listings table
SELECT indexname, indexdef 
FROM pg_indexes 
WHERE tablename = 'listings';

-- Check indexes on users table
SELECT indexname, indexdef 
FROM pg_indexes 
WHERE tablename = 'users';
```

Expected indexes:
- `idx_listings_farmer_id`
- `idx_listings_status`
- `idx_listings_produce_type`
- `idx_users_phone`
- `idx_users_role`

### 12.2 Enable Query Performance Insights

**Dashboard → Database → Query Performance**

Monitor slow queries and optimize as needed.

---

## Quick Command Reference

```bash
# Link to project
supabase link --project-ref YOUR_PROJECT_REF

# Set secrets
supabase secrets set PAYSTACK_SECRET_KEY="sk_test_xxx"

# Deploy functions
supabase functions deploy initialize-payment
supabase functions deploy verify-payment
supabase functions deploy paystack-webhook

# View logs
supabase functions logs initialize-payment --tail

# Test function locally
supabase functions serve initialize-payment

# Check project status
supabase status
```

---

## Completion Checklist

- [ ] Database extensions verified
- [ ] Phone authentication enabled and configured
- [ ] JWT settings configured
- [ ] Edge functions deployed (all 3)
- [ ] Paystack secret key set
- [ ] Storage bucket verified/created
- [ ] Realtime enabled for required tables
- [ ] iOS app updated with new credentials
- [ ] Paystack webhook URL updated
- [ ] Authentication tested
- [ ] Edge functions tested
- [ ] Storage upload tested
- [ ] iOS app tested end-to-end
- [ ] Monitoring alerts configured
- [ ] RLS policies verified

---

## Need Help?

**Check logs:**
```bash
# Edge function logs
supabase functions logs FUNCTION_NAME

# Database logs
# Dashboard → Logs → Postgres Logs

# Auth logs
# Dashboard → Logs → Auth Logs
```

**Common issues:**
- Phone auth not working → Check SMS provider configuration
- Edge functions failing → Check secrets are set correctly
- Storage upload failing → Verify bucket policies
- RLS blocking queries → Check user authentication and role

---

**Next Steps:**
1. Work through this checklist section by section
2. Test each feature as you configure it
3. Update your team with new project details
4. Set up monitoring and alerts
5. Plan for production deployment

**Created:** April 14, 2026
**Project:** Agrolink iOS App - Post-Restoration Setup
