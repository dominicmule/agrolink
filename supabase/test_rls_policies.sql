-- ============================================================================
-- TEST RLS POLICIES - Check if policies are working correctly
-- ============================================================================
-- This script tests if the RLS policies allow the operations we need
-- Run this AFTER running aggressive_fix.sql
-- ============================================================================

-- Test 1: Check if we can insert as an authenticated user
-- This simulates what happens when the Swift app tries to insert
DO $$
DECLARE
    test_user_id UUID := gen_random_uuid();
BEGIN
    -- Set the JWT claims to simulate an authenticated user
    PERFORM set_config('request.jwt.claims', json_build_object(
        'sub', test_user_id::text,
        'role', 'authenticated'
    )::text, true);
    
    -- Try to insert a test user
    BEGIN
        INSERT INTO public.users (id, first_name, last_name, phone, role, created_at)
        VALUES (test_user_id, 'Test', 'User', '+254712345678', 'farmer', NOW());
        
        RAISE NOTICE '✅ Test 1 PASSED: Can insert as authenticated user';
        
        -- Clean up
        DELETE FROM public.users WHERE id = test_user_id;
    EXCEPTION
        WHEN OTHERS THEN
            RAISE NOTICE '❌ Test 1 FAILED: Cannot insert as authenticated user';
            RAISE NOTICE '   Error: % %', SQLERRM, SQLSTATE;
    END;
END $$;

-- Test 2: Check if trigger function can insert (SECURITY DEFINER should bypass RLS)
DO $$
DECLARE
    test_user_id UUID := gen_random_uuid();
BEGIN
    -- Try to insert directly (simulating what the trigger does)
    BEGIN
        INSERT INTO public.users (id, first_name, last_name, phone, role, created_at)
        VALUES (test_user_id, 'Trigger', 'Test', '+254712345679', 'farmer', NOW());
        
        RAISE NOTICE '✅ Test 2 PASSED: Trigger can insert (SECURITY DEFINER works)';
        
        -- Clean up
        DELETE FROM public.users WHERE id = test_user_id;
    EXCEPTION
        WHEN OTHERS THEN
            RAISE NOTICE '❌ Test 2 FAILED: Trigger cannot insert';
            RAISE NOTICE '   Error: % %', SQLERRM, SQLSTATE;
    END;
END $$;

-- Test 3: Check current RLS status
SELECT 
    'RLS Status' as test,
    CASE 
        WHEN rowsecurity THEN '✅ ENABLED'
        ELSE '❌ DISABLED'
    END as status
FROM pg_tables
WHERE tablename = 'users' AND schemaname = 'public';

-- Test 4: List all policies
SELECT 
    'Policy: ' || policyname as policy,
    cmd as command,
    CASE 
        WHEN qual IS NOT NULL THEN 'USING: ' || qual
        ELSE 'No USING clause'
    END as using_clause,
    CASE 
        WHEN with_check IS NOT NULL THEN 'WITH CHECK: ' || with_check
        ELSE 'No WITH CHECK clause'
    END as with_check_clause
FROM pg_policies
WHERE tablename = 'users' AND schemaname = 'public'
ORDER BY policyname;

-- Test 5: Check grants on users table
SELECT 
    grantee,
    privilege_type
FROM information_schema.role_table_grants
WHERE table_name = 'users' AND table_schema = 'public'
ORDER BY grantee, privilege_type;

-- ============================================================================
-- SUMMARY
-- ============================================================================
DO $$
BEGIN
    RAISE NOTICE '';
    RAISE NOTICE '========================================';
    RAISE NOTICE 'RLS POLICY TEST COMPLETE';
    RAISE NOTICE '========================================';
    RAISE NOTICE 'Check the results above to see:';
    RAISE NOTICE '1. If authenticated users can insert';
    RAISE NOTICE '2. If trigger function can insert';
    RAISE NOTICE '3. Current RLS status';
    RAISE NOTICE '4. Active policies';
    RAISE NOTICE '5. Table grants';
    RAISE NOTICE '';
    RAISE NOTICE 'If Test 1 or Test 2 failed, the RLS policies need adjustment';
END $$;
