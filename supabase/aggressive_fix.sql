-- ============================================================================
-- AGGRESSIVE FIX - Temporarily disable RLS and fix the trigger
-- ============================================================================
-- This is a more aggressive approach to fix the signup issue
-- Run this in the Supabase SQL Editor
-- ============================================================================

-- STEP 1: Temporarily disable RLS on users table to test
-- ============================================================================
ALTER TABLE users DISABLE ROW LEVEL SECURITY;

-- STEP 2: Drop ALL existing policies to start fresh
-- ============================================================================
DROP POLICY IF EXISTS "users_select_own" ON users;
DROP POLICY IF EXISTS "users_update_own" ON users;
DROP POLICY IF EXISTS "users_insert_own" ON users;
DROP POLICY IF EXISTS "users_insert_authenticated" ON users;
DROP POLICY IF EXISTS "users_delete_own" ON users;

-- STEP 3: Recreate the trigger function with maximum permissions
-- ============================================================================
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER 
SECURITY DEFINER 
SET search_path = public, auth
LANGUAGE plpgsql
AS $$
DECLARE
    user_phone TEXT;
    first_name TEXT;
    last_name TEXT;
    user_role TEXT;
BEGIN
    -- Get phone number
    user_phone := COALESCE(NEW.phone, NEW.raw_user_meta_data->>'phone', '');
    
    -- Normalize phone number
    IF user_phone != '' THEN
        user_phone := REGEXP_REPLACE(user_phone, '[\s\-]', '', 'g');
        IF user_phone ~ '^0[17]\d{8}$' THEN
            user_phone := '+254' || SUBSTRING(user_phone FROM 2);
        ELSIF user_phone ~ '^254[17]\d{8}$' THEN
            user_phone := '+' || user_phone;
        END IF;
    END IF;
    
    -- Get names from metadata
    first_name := COALESCE(NEW.raw_user_meta_data->>'first_name', 'New');
    last_name := COALESCE(NEW.raw_user_meta_data->>'last_name', 'User');
    user_role := COALESCE(NEW.raw_user_meta_data->>'role', 'farmer');
    
    -- Insert with upsert to handle any conflicts
    INSERT INTO public.users (id, first_name, last_name, phone, role, created_at)
    VALUES (NEW.id, first_name, last_name, user_phone, user_role, NOW())
    ON CONFLICT (id) DO UPDATE SET
        first_name = EXCLUDED.first_name,
        last_name = EXCLUDED.last_name,
        phone = EXCLUDED.phone,
        role = EXCLUDED.role,
        updated_at = NOW();
    
    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        RAISE WARNING 'handle_new_user error: % %', SQLERRM, SQLSTATE;
        RETURN NEW;
END;
$$;

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION handle_new_user() TO authenticated;
GRANT EXECUTE ON FUNCTION handle_new_user() TO service_role;

-- STEP 4: Recreate the trigger
-- ============================================================================
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION handle_new_user();

-- STEP 5: Grant necessary permissions on the users table
-- ============================================================================
GRANT ALL ON public.users TO authenticated;
GRANT ALL ON public.users TO service_role;

-- STEP 6: Create simple, permissive RLS policies
-- ============================================================================

-- Re-enable RLS
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- Allow authenticated users to select their own data
CREATE POLICY "users_select_own" ON users
    FOR SELECT 
    TO authenticated
    USING (auth.uid() = id);

-- Allow authenticated users to insert their own profile
CREATE POLICY "users_insert_own" ON users
    FOR INSERT 
    TO authenticated
    WITH CHECK (auth.uid() = id);

-- Allow authenticated users to update their own data
CREATE POLICY "users_update_own" ON users
    FOR UPDATE 
    TO authenticated
    USING (auth.uid() = id)
    WITH CHECK (auth.uid() = id);

-- STEP 7: Fix any orphaned users
-- ============================================================================
DO $$
DECLARE
    auth_user RECORD;
    user_phone TEXT;
    first_name TEXT;
    last_name TEXT;
    user_role TEXT;
BEGIN
    FOR auth_user IN 
        SELECT au.id, au.phone, au.raw_user_meta_data
        FROM auth.users au
        LEFT JOIN public.users pu ON au.id = pu.id
        WHERE pu.id IS NULL
    LOOP
        user_phone := COALESCE(auth_user.phone, auth_user.raw_user_meta_data->>'phone', '');
        
        IF user_phone != '' THEN
            user_phone := REGEXP_REPLACE(user_phone, '[\s\-]', '', 'g');
            IF user_phone ~ '^0[17]\d{8}$' THEN
                user_phone := '+254' || SUBSTRING(user_phone FROM 2);
            ELSIF user_phone ~ '^254[17]\d{8}$' THEN
                user_phone := '+' || user_phone;
            END IF;
        END IF;
        
        first_name := COALESCE(auth_user.raw_user_meta_data->>'first_name', 'New');
        last_name := COALESCE(auth_user.raw_user_meta_data->>'last_name', 'User');
        user_role := COALESCE(auth_user.raw_user_meta_data->>'role', 'farmer');
        
        INSERT INTO public.users (id, first_name, last_name, phone, role, created_at)
        VALUES (auth_user.id, first_name, last_name, user_phone, user_role, NOW())
        ON CONFLICT (id) DO NOTHING;
        
        RAISE NOTICE 'Fixed orphaned user: %', auth_user.id;
    END LOOP;
END $$;

-- STEP 8: Verify the fix
-- ============================================================================
SELECT 
    'Orphaned users (should be 0):' as check_type,
    COUNT(*) as count
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
WHERE pu.id IS NULL

UNION ALL

SELECT 
    'Total auth users:' as check_type,
    COUNT(*) as count
FROM auth.users

UNION ALL

SELECT 
    'Total public users:' as check_type,
    COUNT(*) as count
FROM public.users;

-- Show recent users
SELECT 
    au.id,
    au.phone as auth_phone,
    pu.first_name,
    pu.last_name,
    pu.phone as profile_phone,
    pu.role,
    au.created_at
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
ORDER BY au.created_at DESC
LIMIT 5;

-- ============================================================================
-- COMPLETION
-- ============================================================================
DO $$
BEGIN
    RAISE NOTICE '✅ Aggressive fix applied';
    RAISE NOTICE '✅ RLS re-enabled with simple policies';
    RAISE NOTICE '✅ Trigger recreated with full permissions';
    RAISE NOTICE '✅ Orphaned users fixed';
    RAISE NOTICE '';
    RAISE NOTICE '🔄 Try signing up again';
    RAISE NOTICE '';
    RAISE NOTICE '⚠️  If this still fails, the issue is likely in your Swift code';
    RAISE NOTICE '    Check that auth.uid() matches the user ID being inserted';
END $$;
