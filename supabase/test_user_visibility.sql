-- Test User Visibility RLS Policies
-- Run this after applying fix_user_visibility.sql to verify it works

-- First, let's see what users exist and their roles
SELECT 
    id,
    first_name,
    last_name,
    role,
    phone
FROM users
ORDER BY role, created_at;

-- Check current RLS policies on users table
SELECT 
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd,
    qual
FROM pg_policies 
WHERE tablename = 'users'
ORDER BY policyname;

-- Test: Can a retailer see farmer profiles?
-- (This would need to be run while authenticated as a retailer)
-- You can test this by logging into your app as a retailer and checking the console logs

-- Verification checklist:
-- ✓ Policy "users_select_own" exists - users can see their own profile
-- ✓ Policy "retailers_view_farmers" exists - retailers can see farmers
-- ✓ Policy "farmers_view_retailers" exists - farmers can see retailers  
-- ✓ Policy "verifiers_view_all_users" exists - verifiers can see everyone

-- Expected result: You should see 4 SELECT policies on the users table
