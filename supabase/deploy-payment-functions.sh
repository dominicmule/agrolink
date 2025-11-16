#!/bin/bash

# Paystack Payment Functions Deployment Script
# This script deploys all payment-related edge functions to Supabase

set -e  # Exit on error

echo "🚀 Deploying Paystack Payment Functions to Supabase"
echo "=================================================="
echo ""

# Check if supabase CLI is installed
if ! command -v supabase &> /dev/null; then
    echo "❌ Error: Supabase CLI is not installed"
    echo "Install it with: npm install -g supabase"
    exit 1
fi

# Check if logged in
if ! supabase projects list &> /dev/null; then
    echo "❌ Error: Not logged in to Supabase"
    echo "Run: supabase login"
    exit 1
fi

# Check if PAYSTACK_SECRET_KEY is set
echo "📝 Checking Paystack secret key..."
if ! supabase secrets list | grep -q "PAYSTACK_SECRET_KEY"; then
    echo "⚠️  Warning: PAYSTACK_SECRET_KEY not found in secrets"
    echo ""
    read -p "Enter your Paystack Secret Key (sk_test_xxx or sk_live_xxx): " secret_key
    
    if [ -z "$secret_key" ]; then
        echo "❌ Error: Secret key cannot be empty"
        exit 1
    fi
    
    echo "Setting PAYSTACK_SECRET_KEY..."
    supabase secrets set PAYSTACK_SECRET_KEY="$secret_key"
    echo "✅ Secret key set successfully"
else
    echo "✅ PAYSTACK_SECRET_KEY already configured"
fi

echo ""
echo "📦 Deploying Edge Functions..."
echo ""

# Deploy initialize-payment function
echo "1️⃣  Deploying initialize-payment..."
if supabase functions deploy initialize-payment; then
    echo "✅ initialize-payment deployed successfully"
else
    echo "❌ Failed to deploy initialize-payment"
    exit 1
fi

echo ""

# Deploy verify-payment function
echo "2️⃣  Deploying verify-payment..."
if supabase functions deploy verify-payment; then
    echo "✅ verify-payment deployed successfully"
else
    echo "❌ Failed to deploy verify-payment"
    exit 1
fi

echo ""

# Deploy paystack-webhook function
echo "3️⃣  Deploying paystack-webhook..."
if supabase functions deploy paystack-webhook; then
    echo "✅ paystack-webhook deployed successfully"
else
    echo "❌ Failed to deploy paystack-webhook"
    exit 1
fi

echo ""
echo "=================================================="
echo "✅ All payment functions deployed successfully!"
echo ""
echo "📋 Next Steps:"
echo "1. Get your project URL: supabase projects list"
echo "2. Configure webhook in Paystack Dashboard:"
echo "   URL: https://YOUR_PROJECT.supabase.co/functions/v1/paystack-webhook"
echo "   Events: charge.success, charge.failed, transfer.success"
echo ""
echo "3. Test the integration:"
echo "   - Run the iOS app"
echo "   - Try making a test purchase"
echo "   - Check function logs: supabase functions logs initialize-payment"
echo ""
echo "🎉 Ready to accept payments!"
