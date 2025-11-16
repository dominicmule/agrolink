-- ============================================================================
-- SIMPLE PHONE AUTH FIX - Working version without complex functions
-- ============================================================================
-- This addresses the phone authentication and RLS issues with simpler approach
-- Run this in your Supabase SQL Editor
-- ============================================================================

-- STEP 1: Drop existing restrictive policies
-- ============================================================================
DROP POLICY IF EXISTS "users_select_own" ON users;
DROP POLICY IF EXISTS "users_insert_own" ON users;
DROP POLICY IF EXISTS "users_update_own" ON users;
DROP POLICY IF EXISTS "users_insert_authenticated" ON users;

-- STEP 2: Create phone-auth-friendly RLS policies
-- ============================================================================

-- Allow authenticated users to select their own data (more permissive)
CREATE POLICY "users_select_phone_auth" ON users
    FOR SELECT 
    TO authenticated
    USING (
        -- Standard case: user can see their own data
        auth.uid() = id
        OR
        -- Phone auth case: allow access during signup flow
        (
            auth.jwt() IS NOT NULL 
            AND phone IS NOT NULL 
            AND (
                phone = COALESCE(
                    auth.jwt()->>'phone',
                    (auth.jwt()->'user_metadata'->>'phone'),
                    (auth.jwt()->'app_metadata'->>'phone')
                )
                OR
                -- Also check if the phone matches the auth user's phone
                EXISTS (
                    SELECT 1 FROM auth.users au 
                    WHERE au.id = auth.uid() 
                    AND au.phone = users.phone
                )
            )
        )
    );

-- Allow authenticated users to insert their own profile
CREATE POLICY "users_insert_authenticated" ON users
    FOR INSERT 
    TO authenticated
    WITH CHECK (
        -- User can insert their own profile
        auth.uid() = id
    );

-- Allow authenticated users to update their own data
CREATE POLICY "users_update_own" ON users
    FOR UPDATE 
    TO authenticated
    USING (auth.uid() = id)
    WITH CHECK (auth.uid() = id);

-- Allow service role full access (for triggers)
CREATE POLICY "users_service_role_all" ON users
    FOR ALL
    TO service_role
    USING (true)
    WITH CHECK (true);

-- STEP 3: Simple trigger function (avoiding complex dollar quoting)
-- ============================================================================
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER 
SECURITY DEFINER 
SET search_path = public, auth
LANGUAGE plpgsql
AS 
'
DECLARE
    user_phone TEXT;
    first_name TEXT;
    last_name TEXT;
    user_role TEXT;
    normalized_phone TEXT;
BEGIN
    -- Extract phone number
    user_phone := COALESCE(
        NEW.phone,
        NEW.raw_user_meta_data->>''phone'',
        NEW.user_metadata->>''phone'',
        ''''
    );
    
    -- Simple phone normalization
    IF user_phone != '''' THEN
        normalized_phone := REGEXP_REPLACE(user_phone, ''[\s\-\(\)]'', '''', ''g'');
        
        IF normalized_phone ~ ''^0[17]\d{8}$'' THEN
            normalized_phone := ''+254'' || SUBSTRING(normalized_phone FROM 2);
        ELSIF normalized_phone ~ ''^254[17]\d{8}$'' THEN
            normalized_phone := ''+'' || normalized_phone;
        ELSIF normalized_phone ~ ''^\+254[17]\d{8}$'' THEN
            normalized_phone := normalized_phone;
        ELSE
            normalized_phone := user_phone;
        END IF;
    ELSE
        normalized_phone := '''';
    END IF;
    
    -- Extract metadata
    first_name := COALESCE(
        NEW.raw_user_meta_data->>''first_name'',
        NEW.user_metadata->>''first_name'',
        ''New''
    );
    
    last_name := COALESCE(
        NEW.raw_user_meta_data->>''last_name'',
        NEW.user_metadata->>''last_name'',
        ''User''
    );
    
    user_role := COALESCE(
        NEW.raw_user_meta_data->>''role'',
        NEW.user_metadata->>''role'',
        ''farmer''
    );
    
    -- Insert user profile
    INSERT INTO public.users (
        id, 
        first_name, 
        last_name, 
        phone, 
        role, 
        created_at
    )
    VALUES (
        NEW.id, 
        first_name, 
        last_name, 
        normalized_phone, 
        user_role::user_role, 
        NOW()
    )
    ON CONFLICT (id) DO UPDATE SET
        first_name = EXCLUDED.first_name,
        last_name = EXCLUDED.last_name,
        phone = EXCLUDED.phone,
        role = EXCLUDED.role,
        updated_at = NOW();
    
    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        -- Log error but don''t fail auth
        RAISE WARNING ''handle_new_user failed: % %'', SQLERRM, SQLSTATE;
        RETURN NEW;
END;
';

-- Grant permissions
GRANT EXECUTE ON FUNCTION handle_new_user() TO authenticated;
GRANT EXECUTE ON FUNCTION handle_new_user() TO service_role;

-- Recreate trigger
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION handle_new_user();

-- STEP 4: Fix orphaned users with simple approach
-- ============================================================================
-- This will create profiles for any auth users that don't have them
INSERT INTO public.users (id, first_name, last_name, phone, role, created_at)
SELECT 
    au.id,
    COALESCE(au.raw_user_meta_data->>'first_name', 'New') as first_name,
    COALESCE(au.raw_user_meta_data->>'last_name', 'User') as last_name,
    CASE 
        WHEN au.phone IS NOT NULL THEN au.phone
        WHEN au.raw_user_meta_data->>'phone' IS NOT NULL THEN au.raw_user_meta_data->>'phone'
        ELSE ''
    END as phone,
    COALESCE(au.raw_user_meta_data->>'role', 'farmer')::user_role as role,
    au.created_at
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
WHERE pu.id IS NULL
ON CONFLICT (id) DO NOTHING;

-- STEP 5: Verify the setup
-- ============================================================================
SELECT 
    'Auth users without profiles' as check_type,
    COUNT(*) as count
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
WHERE pu.id IS NULL

UNION ALL

SELECT 
    'Total auth users' as check_type,
    COUNT(*) as count
FROM auth.users

UNION ALL

SELECT 
    'Total user profiles' as check_type,
    COUNT(*) as count
FROM public.users;

-- Show recent users
SELECT 
    au.id,
    au.phone as auth_phone,
    au.phone_confirmed_at,
    pu.first_name,
    pu.last_name,
    pu.phone as profile_phone,
    pu.role,
    CASE 
        WHEN pu.id IS NULL THEN '❌ NO PROFILE'
        WHEN au.phone_confirmed_at IS NULL THEN '⚠️ PHONE NOT CONFIRMED'
        ELSE '✅ COMPLETE'
    END as status
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
ORDER BY au.created_at DESC
LIMIT 10;

-- Success message
SELECT '✅ Simple phone auth fix applied successfully!' as result;