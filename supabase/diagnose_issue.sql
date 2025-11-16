-- ============================================================================
-- DIAGNOSTIC QUERIES - Run these to understand what's happening
-- ============================================================================

-- 1. Check if trigger exists
SELECT 
    trigger_name, 
    event_manipulation, 
    event_object_table,
    action_statement
FROM information_schema.triggers
WHERE trigger_name = 'on_auth_user_created';

-- 2. Check current RLS policies on users table
SELECT 
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd,
    qual,
    with_check
FROM pg_policies
WHERE tablename = 'users';

-- 3. Check if RLS is enabled
SELECT 
    schemaname,
    tablename,
    rowsecurity
FROM pg_tables
WHERE tablename = 'users';

-- 4. Find orphaned auth users (in auth.users but not in public.users)
SELECT 
    au.id,
    au.phone,
    au.email,
    au.created_at,
    au.raw_user_meta_data,
    CASE 
        WHEN pu.id IS NULL THEN '❌ NO PROFILE'
        ELSE '✅ HAS PROFILE'
    END as profile_status
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
ORDER BY au.created_at DESC
LIMIT 5;

-- 5. Check recent public.users entries
SELECT 
    id,
    first_name,
    last_name,
    phone,
    role,
    created_at
FROM public.users
ORDER BY created_at DESC
LIMIT 5;
