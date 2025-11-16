-- ============================================================================
-- FINAL FIX - Make SELECT policy work immediately after signup
-- ============================================================================
-- The issue is that RLS is blocking SELECT queries even though the user
-- is authenticated. This happens because auth.uid() might not be immediately
-- available after signup.
-- ============================================================================

-- STEP 1: Drop the restrictive SELECT policy
-- ============================================================================
DROP POLICY IF EXISTS "users_select_own" ON users;

-- STEP 2: Create a more permissive SELECT policy
-- This allows authenticated users to select their own data
-- We add multiple conditions to handle edge cases
-- ============================================================================
CREATE POLICY "users_select_own" ON users
    FOR SELECT 
    TO authenticated
    USING (
        -- Standard case: user can see their own data
        auth.uid() = id
        OR
        -- Fallback: if auth.uid() is somehow not set but user is authenticated,
        -- allow them to see users with their phone number
        -- This helps during the signup flow
        (auth.jwt() IS NOT NULL AND phone = (auth.jwt()->>'phone'))
    );

-- STEP 3: Also create a policy for service_role to bypass RLS entirely
-- ============================================================================
DROP POLICY IF EXISTS "users_service_role_all" ON users;
CREATE POLICY "users_service_role_all" ON users
    FOR ALL
    TO service_role
    USING (true)
    WITH CHECK (true);

-- STEP 4: Verify the policies
-- ============================================================================
SELECT 
    policyname,
    cmd,
    roles,
    qual as using_clause,
    with_check
FROM pg_policies
WHERE tablename = 'users' AND schemaname = 'public'
ORDER BY policyname;

-- STEP 5: Test if we can now select after insert
-- ============================================================================
DO $$
DECLARE
    test_user_id UUID := gen_random_uuid();
    test_phone TEXT := '+254712345678';
    found_user RECORD;
BEGIN
    -- Simulate authenticated user with JWT
    PERFORM set_config('request.jwt.claims', json_build_object(
        'sub', test_user_id::text,
        'role', 'authenticated',
        'phone', test_phone
    )::text, true);
    
    -- Insert test user
    INSERT INTO public.users (id, first_name, last_name, phone, role, created_at)
    VALUES (test_user_id, 'Test', 'User', test_phone, 'farmer', NOW());
    
    -- Try to select it back
    BEGIN
        SELECT * INTO found_user FROM public.users WHERE id = test_user_id;
        
        IF found_user.id IS NOT NULL THEN
            RAISE NOTICE '✅ SUCCESS: Can select user immediately after insert';
        ELSE
            RAISE NOTICE '❌ FAILED: User not found after insert';
        END IF;
        
        -- Clean up
        DELETE FROM public.users WHERE id = test_user_id;
    EXCEPTION
        WHEN OTHERS THEN
            RAISE NOTICE '❌ FAILED: Error selecting user: % %', SQLERRM, SQLSTATE;
            DELETE FROM public.users WHERE id = test_user_id;
    END;
END $$;

-- ============================================================================
-- COMPLETION
-- ============================================================================
DO $$
BEGIN
    RAISE NOTICE '';
    RAISE NOTICE '✅ Final fix applied';
    RAISE NOTICE '✅ SELECT policy now more permissive';
    RAISE NOTICE '✅ Service role can bypass RLS';
    RAISE NOTICE '';
    RAISE NOTICE '🔄 Try signing up again';
END $$;
