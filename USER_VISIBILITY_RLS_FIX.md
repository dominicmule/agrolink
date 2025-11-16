# User Visibility RLS Fix

## Problem
Retailers couldn't view farmer details when viewing listings. The error was:
```
User not found with id: 25CA5930-ACBC-4C20-9336-7DE3822E597A
```

But the user existed in the database. The query returned an empty array `[]`.

## Root Cause
The Row-Level Security (RLS) policy on the `users` table was too restrictive:

```sql
CREATE POLICY "users_select_own" ON users
    FOR SELECT USING (auth.uid() = id);
```

This policy only allowed users to view their own profile. When a retailer tried to fetch a farmer's profile to display contact information, the RLS policy blocked the query, returning an empty result.

## Solution
Added additional RLS policies to allow cross-role visibility where needed:

### Helper Function
First, we create a helper function that bypasses RLS to get the current user's role:

```sql
CREATE OR REPLACE FUNCTION get_user_role(user_id UUID)
RETURNS TEXT AS $$
BEGIN
    RETURN (SELECT role FROM users WHERE id = user_id);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
```

The `SECURITY DEFINER` keyword makes this function run with the privileges of the function owner, bypassing RLS and preventing infinite recursion.

### 1. Retailers Can View Farmer Profiles
Retailers need to see farmer contact information when viewing listings they're interested in purchasing from.

```sql
CREATE POLICY "retailers_view_farmers" ON users
    FOR SELECT USING (
        role = 'farmer' 
        AND get_user_role(auth.uid()) = 'retailer'
    );
```

### 2. Farmers Can View Retailer Profiles
Farmers need to see retailer information when responding to demand ads.

```sql
CREATE POLICY "farmers_view_retailers" ON users
    FOR SELECT USING (
        role = 'retailer' 
        AND get_user_role(auth.uid()) = 'farmer'
    );
```

### 3. Verifiers Can View All Profiles
Verifiers need to see all user profiles as part of the verification process.

```sql
CREATE POLICY "verifiers_view_all_users" ON users
    FOR SELECT USING (
        get_user_role(auth.uid()) = 'verifier'
    );
```

## How to Apply the Fix

### Option 1: Quick Fix (Recommended)
Run the dedicated fix script in Supabase SQL Editor:
```sql
-- Run this file in Supabase SQL Editor
supabase/fix_user_visibility.sql
```

### Option 2: Full Reset
If you want to reset the entire database with the updated policies:
```sql
-- Run this file in Supabase SQL Editor
supabase/setup_from_scratch.sql
```

## Security Considerations

### What's Protected
- Users can still only UPDATE their own profiles
- Users can still only INSERT their own profiles
- Sensitive data remains protected by these policies

### What's Now Visible
- Retailers can see: farmer name, phone, farm location (for contacting about listings)
- Farmers can see: retailer name, phone (for responding to demand ads)
- Verifiers can see: all user information (needed for verification)

### What's NOT Visible
- Users cannot see other users of the same role (farmers can't see other farmers, retailers can't see other retailers)
- Password and authentication data remains completely protected by Supabase Auth

## Testing

### Test as Retailer
1. Log in as a retailer
2. View the marketplace listings
3. Click on any listing
4. Farmer details should now load successfully
5. You should see farmer name, phone, and farm location

### Test as Farmer
1. Log in as a farmer
2. View demand ads (if implemented)
3. Retailer contact information should be visible

### Expected Console Output
```
🔍 [SupabaseManager] Fetching user: 25CA5930-ACBC-4C20-9336-7DE3822E597A
📦 [SupabaseManager] Fetch user raw response: [{"id":"25ca5930-acbc-4c20-9336-7de3822e597a","first_name":"John","last_name":"Doe",...}]
✅ [SupabaseManager] User fetched successfully: John Doe
```

## Files Modified
1. `supabase/fix_user_visibility.sql` - Quick fix script (NEW)
2. `supabase/setup_from_scratch.sql` - Updated with new policies
3. `USER_VISIBILITY_RLS_FIX.md` - This documentation (NEW)

## Why This Design is Secure

The policies use role-based access control:
- They check the current user's role before granting access
- They only allow viewing profiles of users with different roles (cross-role visibility)
- They maintain the principle of least privilege - users only see what they need for their business function
- All write operations (INSERT, UPDATE, DELETE) remain restricted to the user's own profile

This is a common pattern in marketplace applications where buyers need to contact sellers and vice versa.
