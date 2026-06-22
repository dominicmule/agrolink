# Supabase Project Restoration Guide

This guide will help you restore your Agrolink Supabase project to a new instance.

## Prerequisites Checklist

- [ ] PostgreSQL 17+ installed (includes psql)
- [ ] Supabase CLI installed (`npm install -g supabase`)
- [ ] Database backup file downloaded from old project
- [ ] Storage objects downloaded (if any)
- [ ] New Supabase project created

## Step 1: Install PostgreSQL and psql

Since psql is not currently installed, follow these steps:

### macOS Installation

```bash
# Install Homebrew (if not already installed)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install PostgreSQL 17
brew install postgresql@17

# Add to PATH
echo 'export PATH="/opt/homebrew/opt/postgresql@17/bin:$PATH"' >> ~/.zshrc

# Restart terminal or reload config
source ~/.zshrc

# Verify installation
psql --version
```

Expected output: `psql (PostgreSQL) 17.x`

## Step 2: Create New Supabase Project

1. Go to https://supabase.com/dashboard
2. Click "New Project"
3. Choose your organization
4. Set project name: `agrolink-restored` (or your preferred name)
5. Set a strong database password (save this!)
6. Choose region closest to your users (Kenya → use Frankfurt or Singapore)
7. Click "Create new project"
8. Wait for project to be ready (~2 minutes)

## Step 3: Configure New Project

### 3.1 Enable Required Extensions

Go to Database → Extensions and enable:
- [x] uuid-ossp (for UUID generation)
- [x] pg_net (if using webhooks)

### 3.2 Enable Phone Authentication

1. Go to Authentication → Providers
2. Enable "Phone" provider
3. Configure SMS provider (Twilio/MessageBird/Vonage):
   - Add your provider credentials
   - Set up phone number verification

### 3.3 Configure JWT Settings

Go to Authentication → Settings:
- JWT expiry: 3600 seconds (1 hour)
- Refresh token expiry: 2592000 seconds (30 days)
- Enable automatic token refresh

## Step 4: Restore Database

### Option A: Using Backup File (If You Have One)

```bash
# Get your new project connection string
# Dashboard → Settings → Database → Connection string (Session pooler)

# Reset database password if needed
# Dashboard → Settings → Database → Reset database password

# Connection string format:
# postgresql://postgres.[PROJECT-REF]:[PASSWORD]@aws-0-us-east-1.pooler.supabase.com:5432/postgres

# Unzip backup if it's .gz format
gunzip backup_name.backup.gz

# Restore the backup
psql -d "postgresql://postgres.[PROJECT-REF]:[PASSWORD]@aws-0-us-east-1.pooler.supabase.com:5432/postgres" -f ./backup_name.backup
```

**Note:** You'll see errors like "object already exists" - this is normal and expected.

### Option B: Using Setup Script (Recommended if no backup)

Since you have a complete `setup_from_scratch.sql` script:

```bash
# Get connection string from Dashboard → Settings → Database

# Run the setup script
psql -d "YOUR_CONNECTION_STRING" -f supabase/setup_from_scratch.sql
```

This will create:
- All tables (users, listings, verifications, demand_ads, orders)
- All RLS policies
- All triggers and functions
- Storage bucket configuration
- Authentication handlers

## Step 5: Deploy Edge Functions

### 5.1 Install Supabase CLI

```bash
npm install -g supabase
```

### 5.2 Login to Supabase

```bash
supabase login
```

### 5.3 Link to Your Project

```bash
# Get project ref from Dashboard → Settings → General
supabase link --project-ref YOUR_PROJECT_REF
```

### 5.4 Deploy Payment Functions

```bash
# Make script executable
chmod +x supabase/deploy-payment-functions.sh

# Run deployment script
./supabase/deploy-payment-functions.sh
```

Or deploy manually:

```bash
# Set Paystack secret key
supabase secrets set PAYSTACK_SECRET_KEY="sk_test_YOUR_KEY"

# Deploy functions
supabase functions deploy initialize-payment
supabase functions deploy verify-payment
supabase functions deploy paystack-webhook
```

## Step 6: Configure Storage

### 6.1 Verify Storage Bucket

Go to Storage → Buckets:
- Bucket name: `produce-photos`
- Public: Yes
- File size limit: 5MB
- Allowed MIME types: image/jpeg, image/png

If not created by the setup script, create it manually.

### 6.2 Restore Storage Objects (If You Have Them)

If you downloaded storage objects from the old project:

1. Use the Google Colab script provided by Supabase
2. Or manually upload through Dashboard → Storage → produce-photos

## Step 7: Update iOS App Configuration

### 7.1 Get New Project Credentials

From Dashboard → Settings → API:
- Project URL: `https://YOUR_PROJECT_REF.supabase.co`
- Anon/Public Key: `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...`

### 7.2 Update SupabaseConfig.plist

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>SUPABASE_URL</key>
    <string>https://YOUR_NEW_PROJECT_REF.supabase.co</string>
    <key>SUPABASE_ANON_KEY</key>
    <string>YOUR_NEW_ANON_KEY</string>
</dict>
</plist>
```

### 7.3 Update Paystack Configuration (if needed)

In `agrolink/Managers/AppConfig.swift`, verify Paystack keys are correct.

## Step 8: Configure Paystack Webhook

1. Go to Paystack Dashboard → Settings → Webhooks
2. Add webhook URL: `https://YOUR_PROJECT_REF.supabase.co/functions/v1/paystack-webhook`
3. Select events:
   - charge.success
   - charge.failed
   - transfer.success

## Step 9: Test the Restoration

### 9.1 Test Database Connection

```bash
# Connect to database
psql -d "YOUR_CONNECTION_STRING"

# Check tables exist
\dt

# Check users table
SELECT COUNT(*) FROM users;

# Exit
\q
```

### 9.2 Test Authentication

1. Build and run iOS app
2. Try signing up with a test phone number
3. Verify user is created in Dashboard → Authentication → Users
4. Verify user profile created in Dashboard → Table Editor → users

### 9.3 Test Core Features

- [ ] User signup/login
- [ ] Create listing (farmer)
- [ ] View marketplace (retailer)
- [ ] Verify listing (verifier)
- [ ] Create demand ad (retailer)
- [ ] Make test payment

### 9.4 Check Edge Functions

```bash
# View function logs
supabase functions logs initialize-payment
supabase functions logs verify-payment
supabase functions logs paystack-webhook
```

## Step 10: Data Migration (If Needed)

If you need to migrate existing user data:

### Export from Old Project

```sql
-- Export users
COPY (SELECT * FROM users) TO '/tmp/users.csv' CSV HEADER;

-- Export listings
COPY (SELECT * FROM listings) TO '/tmp/listings.csv' CSV HEADER;

-- Export demand_ads
COPY (SELECT * FROM demand_ads) TO '/tmp/demand_ads.csv' CSV HEADER;
```

### Import to New Project

```sql
-- Import users
COPY users FROM '/tmp/users.csv' CSV HEADER;

-- Import listings
COPY listings FROM '/tmp/listings.csv' CSV HEADER;

-- Import demand_ads
COPY demand_ads FROM '/tmp/demand_ads.csv' CSV HEADER;
```

## Troubleshooting

### "psql: command not found"
- PostgreSQL not installed or not in PATH
- Follow Step 1 installation instructions
- Restart terminal after installation

### "connection to server failed"
- Check connection string is correct
- Verify database password was reset and is current
- Wait a few minutes after password reset

### "Wrong password"
- Reset database password in Dashboard → Settings → Database
- Wait 2-3 minutes for password to propagate
- Try again with new password

### "object already exists" errors
- These are normal when restoring to a new Supabase project
- The restore process skips these and continues
- Not a problem unless restore fails completely

### Edge functions not deploying
- Verify Supabase CLI is installed: `supabase --version`
- Verify logged in: `supabase projects list`
- Verify linked to project: `supabase link --project-ref YOUR_REF`

### RLS policies blocking access
- Check user is authenticated: Dashboard → Authentication → Users
- Verify user has correct role in users table
- Check RLS policies in Dashboard → Authentication → Policies

## Post-Restoration Checklist

- [ ] PostgreSQL installed and psql working
- [ ] New Supabase project created
- [ ] Database schema restored/created
- [ ] Edge functions deployed
- [ ] Paystack webhook configured
- [ ] iOS app updated with new credentials
- [ ] Authentication tested
- [ ] Core features tested
- [ ] Storage working
- [ ] Payment flow tested

## Important Files Reference

- Database schema: `supabase/setup_from_scratch.sql`
- Edge functions: `supabase/functions/`
- Deployment script: `supabase/deploy-payment-functions.sh`
- App config: `agrolink/SupabaseConfig.plist`
- Paystack config: `agrolink/Managers/AppConfig.swift`

## Need Help?

If you encounter issues:
1. Check Supabase logs: Dashboard → Logs
2. Check function logs: `supabase functions logs FUNCTION_NAME`
3. Review RLS policies: Dashboard → Authentication → Policies
4. Contact Supabase support if restore fails

## Next Steps After Restoration

1. Test all features thoroughly
2. Monitor error logs for issues
3. Set up monitoring/alerts
4. Update documentation with new project details
5. Inform team of new project URL
6. Update any external integrations
7. Set up backups for new project

---

**Created:** April 13, 2026
**Project:** Agrolink iOS App
**Database:** PostgreSQL 17 + Supabase
