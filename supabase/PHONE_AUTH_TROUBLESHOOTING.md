# Phone Auth Troubleshooting Guide

## Current Issues
- ⚠️ Auth session missing after signup
- ⚠️ Query returning 0 rows despite successful queries
- 📱 Phone confirmations enabled requiring OTP verification

## Root Causes

### 1. Phone Confirmation Flow
Your Supabase settings show **phone confirmations are enabled**. This means:
- Users must verify OTP before they can access their data
- The session is not fully established until phone is confirmed
- RLS policies block access until `phone_confirmed_at` is set

### 2. RLS Policy Issues
The current RLS policies are too restrictive for the phone auth flow:
- `auth.uid()` might not be immediately available after signup
- Phone confirmation creates a delay in session establishment
- Policies don't account for phone-based user identification

## Solutions

### Option 1: Disable Phone Confirmations (Recommended for Development)

In your Supabase dashboard:
1. Go to Authentication → Settings
2. Under "Phone" section
3. **Disable "Enable phone confirmations"**
4. Save changes

This allows immediate access after signup with phone + password.

### Option 2: Implement Full OTP Flow (Production Ready)

If you want to keep phone confirmations enabled:

1. **Run the SQL fix:**
   ```sql
   -- Run supabase/phone_auth_signup_fix.sql in your SQL Editor
   ```

2. **Update your Swift signup flow:**
   ```swift
   // After signUp call, check if phone confirmation is needed
   if authResponse.user.phoneConfirmedAt == nil {
       // Show OTP input screen
       // Call verifyPhone(phone:otp:) when user enters OTP
   }
   ```

3. **Add OTP verification to your UI:**
   - Show OTP input screen after signup
   - Call `SupabaseManager.shared.verifyPhone(phone: phone, otp: otp)`
   - Handle resend OTP with `SupabaseManager.shared.resendOTP(phone: phone)`

### Option 3: Hybrid Approach

Keep phone confirmations but make policies more permissive during signup:

1. Run the SQL fix (already created)
2. Users can access basic features immediately
3. Require phone confirmation for sensitive operations

## Testing Your Fix

### 1. Run the SQL Fix
```sql
-- Copy and run supabase/phone_auth_signup_fix.sql
```

### 2. Test Signup Flow
```swift
do {
    let user = try await SupabaseManager.shared.signUp(
        phone: "0712345678",
        password: "testpass123",
        firstName: "Test",
        lastName: "User",
        role: .farmer
    )
    print("✅ Signup successful: \(user.firstName)")
} catch {
    print("❌ Signup failed: \(error)")
}
```

### 3. Check Database
```sql
-- Verify user was created
SELECT 
    au.id,
    au.phone,
    au.phone_confirmed_at,
    pu.first_name,
    pu.phone as profile_phone
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
ORDER BY au.created_at DESC
LIMIT 5;
```

## Expected Behavior After Fix

### With Phone Confirmations Disabled:
- ✅ Immediate signup and access
- ✅ No OTP required
- ✅ Session available immediately

### With Phone Confirmations Enabled:
- ✅ Signup creates auth user
- ✅ User profile created by trigger
- ⚠️ Limited access until OTP verified
- ✅ Full access after OTP verification

## Monitoring

Add these logs to track the flow:

```swift
// In your signup flow
print("📱 Phone confirmations enabled: \(authResponse.user.phoneConfirmedAt == nil)")
print("🔐 Session established: \(try? await client.auth.session != nil)")
print("👤 User profile created: \(user != nil)")
```

## Next Steps

1. **Choose your approach** (disable confirmations vs full OTP flow)
2. **Run the SQL fix** (`supabase/phone_auth_signup_fix.sql`)
3. **Test the signup flow**
4. **Update your UI** if keeping OTP flow
5. **Monitor the logs** to ensure everything works

## Common Pitfalls

- Don't mix phone auth with email auth metadata
- Ensure phone numbers are properly normalized
- Wait for session establishment before querying user data
- Handle the case where trigger fails to create user profile
- Test with actual phone numbers if using real SMS provider