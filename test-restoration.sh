#!/bin/bash

# Agrolink Restoration Verification Script
# Run this to verify your Supabase restoration is complete

set -e

echo "🔍 Agrolink Restoration Verification"
echo "====================================="
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if supabase CLI is installed
echo "1. Checking Supabase CLI..."
if command -v supabase &> /dev/null; then
    echo -e "${GREEN}✓${NC} Supabase CLI installed: $(supabase --version)"
else
    echo -e "${RED}✗${NC} Supabase CLI not found"
    exit 1
fi
echo ""

# Check if project is linked
echo "2. Checking project link..."
if supabase status &> /dev/null; then
    echo -e "${GREEN}✓${NC} Project linked successfully"
    supabase status
else
    echo -e "${RED}✗${NC} Project not linked. Run: supabase link --project-ref YOUR_PROJECT_REF"
    exit 1
fi
echo ""

# Check edge functions
echo "3. Checking edge functions..."
FUNCTIONS=$(supabase functions list 2>/dev/null || echo "")
if echo "$FUNCTIONS" | grep -q "initialize-payment"; then
    echo -e "${GREEN}✓${NC} initialize-payment deployed"
else
    echo -e "${RED}✗${NC} initialize-payment not deployed"
fi

if echo "$FUNCTIONS" | grep -q "verify-payment"; then
    echo -e "${GREEN}✓${NC} verify-payment deployed"
else
    echo -e "${RED}✗${NC} verify-payment not deployed"
fi

if echo "$FUNCTIONS" | grep -q "paystack-webhook"; then
    echo -e "${GREEN}✓${NC} paystack-webhook deployed"
else
    echo -e "${RED}✗${NC} paystack-webhook not deployed"
fi
echo ""

# Check secrets
echo "4. Checking secrets..."
SECRETS=$(supabase secrets list 2>/dev/null || echo "")
if echo "$SECRETS" | grep -q "PAYSTACK_SECRET_KEY"; then
    echo -e "${GREEN}✓${NC} PAYSTACK_SECRET_KEY configured"
else
    echo -e "${YELLOW}⚠${NC} PAYSTACK_SECRET_KEY not set"
    echo "   Run: supabase secrets set PAYSTACK_SECRET_KEY=\"sk_test_xxx\""
fi
echo ""

# Check iOS config
echo "5. Checking iOS configuration..."
if [ -f "agrolink/SupabaseConfig.plist" ]; then
    echo -e "${GREEN}✓${NC} SupabaseConfig.plist exists"
    
    # Check if it contains placeholder values
    if grep -q "your-project.supabase.co" agrolink/SupabaseConfig.plist; then
        echo -e "${YELLOW}⚠${NC} Config contains placeholder values - needs updating"
    else
        echo -e "${GREEN}✓${NC} Config appears to be updated"
    fi
else
    echo -e "${RED}✗${NC} SupabaseConfig.plist not found"
fi
echo ""

# Summary
echo "====================================="
echo "📋 Next Steps:"
echo ""
echo "1. Configure Phone Authentication:"
echo "   Dashboard → Authentication → Providers → Enable Phone"
echo ""
echo "2. Update Paystack Webhook:"
echo "   https://dashboard.paystack.com/#/settings/webhooks"
echo "   Add: https://YOUR_PROJECT.supabase.co/functions/v1/paystack-webhook"
echo ""
echo "3. Test the app:"
echo "   - Build and run in Xcode"
echo "   - Try signing up with a phone number"
echo "   - Create a test listing"
echo "   - Make a test payment"
echo ""
echo "4. Monitor logs:"
echo "   supabase functions logs initialize-payment --tail"
echo ""
echo "✅ Restoration verification complete!"
