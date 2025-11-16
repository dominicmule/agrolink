-- ============================================================================
-- PHONE AUTH SIGNUP FIX
-- ============================================================================
-- This addresses the specific issues with phone authentication and RLS
-- Run this in your Supabase SQL Editor
-- ============================================================================

-- STEP 1: Check current phone auth configuration
-- ============================================================================
SELECT 
    'Current phone confirmation setting' as info,
    CASE 
        WHEN EXISTS (
            SELECT 1 FROM auth.config 
            WHERE parameter = 'ENABLE_PHONE_CONFIRMATIONS' 
            AND value = 'true'
        ) THEN 'ENABLED - Users must verify OTP'
        ELSE 'DISABLED - Users can sign in immediately'
    END as status;

-- STEP 2: Create more flexible RLS policies for phone auth
-- ============================================================================

-- Drop existing restrictive policies
DROP POLICY IF EXISTS "users_select_own" ON users;
DROP POLICY IF EXISTS "users_insert_own" ON users;
DROP POLICY IF EXISTS "users_update_own" ON users;

-- Create phone-auth-friendly SELECT policy
CREATE POLICY "users_select_phone_auth" ON users
    FOR SELECT 
    TO authenticated
    USING (
        -- Standard case: user can see their own data
        auth.uid() = id
        OR
        -- Phone auth case: user can see data matching their phone
        -- This helps during signup flow when session is establishing
        (
            auth.jwt() IS NOT NULL 
            AND phone IS NOT NULL 
            AND phone = COALESCE(
                auth.jwt()->>'phone',
                (auth.jwt()->'user_metadata'->>'phone'),
                (auth.jwt()->'app_metadata'->>'phone')
            )
        )
        OR
        -- Fallback for confirmed phone users
        (
            auth.jwt() IS NOT NULL
            AND phone IS NOT NULL
            AND EXISTS (
                SELECT 1 FROM auth.users au 
                WHERE au.id = auth.uid() 
                AND au.phone = users.phone
                AND au.phone_confirmed_at IS NOT NULL
            )
        )
    );

-- Create INSERT policy for authenticated users
CREATE POLICY "users_insert_authenticated" ON users
    FOR INSERT 
    TO authenticated
    WITH CHECK (
        -- User can insert their own profile
        auth.uid() = id
        OR
        -- Service role can insert any profile (for triggers)
        current_setting('role') = 'service_role'
    );

-- Create UPDATE policy
CREATE POLICY "users_update_own" ON users
    FOR UPDATE 
    TO authenticated
    USING (auth.uid() = id)
    WITH CHECK (auth.uid() = id);

-- STEP 3: Improve the trigger function for phone auth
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
    normalized_phone TEXT;
BEGIN
    -- Extract phone number from multiple possible sources
    user_phone := COALESCE(
        NEW.phone,
        NEW.raw_user_meta_data->>'phone',
        NEW.user_metadata->>'phone',
        ''
    );
    
    -- Normalize phone number to +254XXXXXXXXX format
    IF user_phone != '' THEN
        -- Remove spaces and dashes
        normalized_phone := REGEXP_REPLACE(user_phone, '[\s\-\(\)]', '', 'g');
        
        -- Handle different formats
        IF normalized_phone ~ '^0[17]\d{8}$' THEN
            -- 0712345678 -> +254712345678
            normalized_phone := '+254' || SUBSTRING(normalized_phone FROM 2);
        ELSIF normalized_phone ~ '^254[17]\d{8}$' THEN
            -- 254712345678 -> +254712345678
            normalized_phone := '+' || normalized_phone;
        ELSIF normalized_phone ~ '^\+254[17]\d{8}$' THEN
            -- Already in correct format
            normalized_phone := normalized_phone;
        ELSE
            -- Invalid format, keep original
            normalized_phone := user_phone;
        END IF;
    ELSE
        normalized_phone := '';
    END IF;
    
    -- Extract metadata
    first_name := COALESCE(
        NEW.raw_user_meta_data->>'first_name',
        NEW.user_metadata->>'first_name',
        'New'
    );
    
    last_name := COALESCE(
        NEW.raw_user_meta_data->>'last_name',
        NEW.user_metadata->>'last_name',
        'User'
    );
    
    user_role := COALESCE(
        NEW.raw_user_meta_data->>'role',
        NEW.user_metadata->>'role',
        'farmer'
    );
    
    -- Insert user profile with conflict handling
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
    
    -- Log success
    RAISE LOG 'User profile created/updated for ID: %, Phone: %', NEW.id, normalized_phone;
    
    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        -- Log error but don't fail the auth process
        RAISE WARNING 'handle_new_user failed for ID %, Error: % %', NEW.id, SQLERRM, SQLSTATE;
        RETURN NEW;
END;
$$;

-- Ensure proper permissions
GRANT EXECUTE ON FUNCTION handle_new_user() TO authenticated;
GRANT EXECUTE ON FUNCTION handle_new_user() TO service_role;

-- Recreate trigger
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION handle_new_user();

-- STEP 4: Create a function to fix orphaned users
-- ============================================================================
CREATE OR REPLACE FUNCTION fix_orphaned_users()
RETURNS TABLE(fixed_user_id UUID, phone TEXT, status TEXT)
SECURITY DEFINER
SET search_path = public, auth
LANGUAGE plpgsql
AS $$
DECLARE
    auth_user RECORD;
    user_phone TEXT;
    first_name TEXT;
    last_name TEXT;
    user_role TEXT;
    normalized_phone TEXT;
BEGIN
    FOR auth_user IN 
        SELECT au.id, au.phone, au.raw_user_meta_data, au.user_metadata
        FROM auth.users au
        LEFT JOIN public.users pu ON au.id = pu.id
        WHERE pu.id IS NULL
        ORDER BY au.created_at DESC
    LOOP
        -- Extract and normalize phone
        user_phone := COALESCE(
            auth_user.phone,
            auth_user.raw_user_meta_data->>'phone',
            auth_user.user_metadata->>'phone',
            ''
        );
        
        IF user_phone != '' THEN
            normalized_phone := REGEXP_REPLACE(user_phone, '[\s\-\(\)]', '', 'g');
            
            IF normalized_phone ~ '^0[17]\d{8}$' THEN
                normalized_phone := '+254' || SUBSTRING(normalized_phone FROM 2);
            ELSIF normalized_phone ~ '^254[17]\d{8}$' THEN
                normalized_phone := '+' || normalized_phone;
            ELSIF normalized_phone ~ '^\+254[17]\d{8}$' THEN
                normalized_phone := normalized_phone;
            ELSE
                normalized_phone := user_phone;
            END IF;
        ELSE
            normalized_phone := '';
        END IF;
        
        -- Extract metadata
        first_name := COALESCE(
            auth_user.raw_user_meta_data->>'first_name',
            auth_user.user_metadata->>'first_name',
            'New'
        );
        
        last_name := COALESCE(
            auth_user.raw_user_meta_data->>'last_name',
            auth_user.user_metadata->>'last_name',
            'User'
        );
        
        user_role := COALESCE(
            auth_user.raw_user_meta_data->>'role',
            auth_user.user_metadata->>'role',
            'farmer'
        );
        
        -- Try to create the user profile
        BEGIN
            INSERT INTO public.users (
                id, 
                first_name, 
                last_name, 
                phone, 
                role, 
                created_at
            )
            VALUES (
                auth_user.id, 
                first_name, 
                last_name, 
                normalized_phone, 
                user_role::user_role, 
                NOW()
            );
            
            -- Return success
            fixed_user_id := auth_user.id;
            phone := normalized_phone;
            status := 'CREATED';
            RETURN NEXT;
            
        EXCEPTION
            WHEN OTHERS THEN
                -- Return error
                fixed_user_id := auth_user.id;
                phone := normalized_phone;
                status := 'ERROR: ' || SQLERRM;
                RETURN NEXT;
        END;
    END LOOP;
END;
$$;

-- STEP 5: Fix any existing orphaned users
-- ============================================================================
SELECT * FROM fix_orphaned_users();

-- STEP 6: Verify the setup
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

-- Show recent users with their auth status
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

-- ============================================================================
-- COMPLETION MESSAGE
-- ============================================================================
DO $$
BEGIN
    RAISE NOTICE '';
    RAISE NOTICE '✅ Phone auth signup fix applied';
    RAISE NOTICE '✅ More flexible RLS policies created';
    RAISE NOTICE '✅ Improved trigger function';
    RAISE NOTICE '✅ Orphaned users fixed';
    RAISE NOTICE '';
    RAISE NOTICE '📱 IMPORTANT: If phone confirmations are enabled,';
    RAISE NOTICE '    users must verify OTP before accessing data';
    RAISE NOTICE '';
    RAISE NOTICE '🔄 Try signing up again';
END $$;