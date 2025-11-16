-- ============================================================================
-- FIX SIGNUP ISSUE - RLS Policy and Trigger Debugging
-- ============================================================================
-- This script fixes the signup issue where users can't be created in public.users
-- Run this in the Supabase SQL Editor
-- ============================================================================

-- STEP 1: Check if the trigger function exists and recreate it with better error handling
-- ============================================================================

CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER 
SECURITY DEFINER 
SET search_path = public
LANGUAGE plpgsql
AS $$
DECLARE
    user_phone TEXT;
    first_name TEXT;
    last_name TEXT;
    user_role TEXT;
BEGIN
    -- Log the trigger execution
    RAISE NOTICE 'handle_new_user trigger fired for user ID: %', NEW.id;
    
    -- Get phone number (from NEW.phone for phone auth, or from metadata)
    user_phone := COALESCE(NEW.phone, NEW.raw_user_meta_data->>'phone', '');
    
    -- Normalize phone number if it exists
    IF user_phone != '' THEN
        -- Remove spaces/dashes
        user_phone := REGEXP_REPLACE(user_phone, '[\s\-]', '', 'g');
        -- Normalize to +254 format
        IF user_phone ~ '^0[17]\d{8}$' THEN
            user_phone := '+254' || SUBSTRING(user_phone FROM 2);
        ELSIF user_phone ~ '^254[17]\d{8}$' THEN
            user_phone := '+' || user_phone;
        END IF;
    END IF;
    
    -- Get first_name and last_name from metadata
    first_name := COALESCE(NEW.raw_user_meta_data->>'first_name', '');
    last_name := COALESCE(NEW.raw_user_meta_data->>'last_name', '');
    
    -- If not provided separately, try to split 'name' field
    IF first_name = '' OR last_name = '' THEN
        DECLARE
            full_name TEXT;
            name_parts TEXT[];
        BEGIN
            full_name := COALESCE(NEW.raw_user_meta_data->>'name', 'New');
            name_parts := string_to_array(trim(full_name), ' ');
            IF array_length(name_parts, 1) >= 2 THEN
                first_name := name_parts[1];
                last_name := array_to_string(name_parts[2:], ' ');
            ELSIF array_length(name_parts, 1) = 1 THEN
                first_name := name_parts[1];
                last_name := 'User';
            ELSE
                first_name := 'New';
                last_name := 'User';
            END IF;
        END;
    END IF;
    
    -- Default values if still empty
    IF first_name = '' THEN first_name := 'New'; END IF;
    IF last_name = '' THEN last_name := 'User'; END IF;
    
    -- Get role from metadata
    user_role := COALESCE(NEW.raw_user_meta_data->>'role', 'farmer');
    
    -- Log what we're about to insert
    RAISE NOTICE 'Inserting user: id=%, phone=%, first_name=%, last_name=%, role=%', 
        NEW.id, user_phone, first_name, last_name, user_role;
    
    -- Insert user profile with ON CONFLICT to handle duplicates
    INSERT INTO public.users (id, first_name, last_name, phone, role, created_at)
    VALUES (
        NEW.id,
        first_name,
        last_name,
        user_phone,
        user_role,
        NOW()
    )
    ON CONFLICT (id) DO UPDATE SET
        first_name = EXCLUDED.first_name,
        last_name = EXCLUDED.last_name,
        phone = EXCLUDED.phone,
        role = EXCLUDED.role,
        updated_at = NOW();
    
    RAISE NOTICE 'User profile created/updated successfully for ID: %', NEW.id;
    
    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        -- Log the error but don't fail the auth signup
        RAISE WARNING 'Error in handle_new_user trigger: % %', SQLERRM, SQLSTATE;
        RETURN NEW;
END;
$$;

-- STEP 2: Recreate the trigger
-- ============================================================================

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION handle_new_user();

-- STEP 3: Fix RLS policies to allow service role and authenticated users
-- ============================================================================

-- Drop existing insert policy
DROP POLICY IF EXISTS "users_insert_own" ON users;

-- Create a more permissive insert policy that allows:
-- 1. Users to insert their own profile (auth.uid() = id)
-- 2. Service role to insert (for trigger)
CREATE POLICY "users_insert_own" ON users
    FOR INSERT 
    WITH CHECK (
        auth.uid() = id 
        OR auth.jwt()->>'role' = 'service_role'
    );

-- STEP 4: Add a policy to allow authenticated users to insert during signup
-- This is needed because the trigger runs with SECURITY DEFINER but the
-- subsequent client insert might not have the right permissions
-- ============================================================================

DROP POLICY IF EXISTS "users_insert_authenticated" ON users;
CREATE POLICY "users_insert_authenticated" ON users
    FOR INSERT 
    WITH CHECK (auth.role() = 'authenticated' AND auth.uid() = id);

-- STEP 5: Verify phone constraint isn't too strict
-- ============================================================================

-- Temporarily drop the phone validation constraint to see if that's the issue
ALTER TABLE users DROP CONSTRAINT IF EXISTS check_phone_format;

-- Add it back with better error handling
ALTER TABLE users ADD CONSTRAINT check_phone_format
    CHECK (
        phone IS NULL 
        OR phone = '' 
        OR phone ~ '^(\+254|254|0)[17]\d{8}$'
    );

-- STEP 6: Check for orphaned auth users and create their profiles
-- ============================================================================

-- This will create profiles for any auth users that don't have a profile yet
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
        -- Get phone number
        user_phone := COALESCE(auth_user.phone, auth_user.raw_user_meta_data->>'phone', '');
        
        -- Normalize phone number
        IF user_phone != '' THEN
            user_phone := REGEXP_REPLACE(user_phone, '[\s\-]', '', 'g');
            IF user_phone ~ '^0[17]\d{8}$' THEN
                user_phone := '+254' || SUBSTRING(user_phone FROM 2);
            ELSIF user_phone ~ '^254[17]\d{8}$' THEN
                user_phone := '+' || user_phone;
            END IF;
        END IF;
        
        -- Get names
        first_name := COALESCE(auth_user.raw_user_meta_data->>'first_name', 'New');
        last_name := COALESCE(auth_user.raw_user_meta_data->>'last_name', 'User');
        user_role := COALESCE(auth_user.raw_user_meta_data->>'role', 'farmer');
        
        -- Insert the user profile
        BEGIN
            INSERT INTO public.users (id, first_name, last_name, phone, role, created_at)
            VALUES (
                auth_user.id,
                first_name,
                last_name,
                user_phone,
                user_role,
                NOW()
            );
            RAISE NOTICE 'Created profile for orphaned user: %', auth_user.id;
        EXCEPTION
            WHEN OTHERS THEN
                RAISE WARNING 'Failed to create profile for user %: % %', auth_user.id, SQLERRM, SQLSTATE;
        END;
    END LOOP;
END $$;

-- STEP 7: Verification
-- ============================================================================

-- Check if there are any orphaned auth users
SELECT 
    COUNT(*) as orphaned_users,
    'Users in auth.users without public.users profile' as description
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
WHERE pu.id IS NULL;

-- Show recent auth users and their profiles
SELECT 
    au.id,
    au.phone as auth_phone,
    au.created_at as auth_created,
    pu.phone as profile_phone,
    pu.first_name,
    pu.last_name,
    pu.role,
    CASE 
        WHEN pu.id IS NULL THEN 'MISSING PROFILE'
        ELSE 'OK'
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
    RAISE NOTICE '✅ Signup issue fixes applied';
    RAISE NOTICE '✅ Trigger function recreated with better error handling';
    RAISE NOTICE '✅ RLS policies updated to allow authenticated inserts';
    RAISE NOTICE '✅ Phone constraint relaxed';
    RAISE NOTICE '✅ Orphaned users processed';
    RAISE NOTICE '';
    RAISE NOTICE '📝 Check the query results above to verify:';
    RAISE NOTICE '   - Number of orphaned users (should be 0)';
    RAISE NOTICE '   - Recent users and their profile status';
    RAISE NOTICE '';
    RAISE NOTICE '🔄 Try signing up again in your app';
END $$;
