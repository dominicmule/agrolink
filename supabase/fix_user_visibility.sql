-- Fix: Allow retailers to view farmer profiles when viewing listings
-- This is needed so retailers can see farmer contact information for listings they're interested in

-- Helper function to get current user's role (bypasses RLS with SECURITY DEFINER)
CREATE OR REPLACE FUNCTION get_user_role(user_id UUID)
RETURNS TEXT AS $$
BEGIN
    RETURN (SELECT role FROM users WHERE id = user_id);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Drop the existing restrictive policy
DROP POLICY IF EXISTS "users_select_own" ON users;

-- Users can view their own profile
CREATE POLICY "users_select_own" ON users
    FOR SELECT USING (auth.uid() = id);

-- Retailers can view farmer profiles (for contact information when viewing listings)
DROP POLICY IF EXISTS "retailers_view_farmers" ON users;
CREATE POLICY "retailers_view_farmers" ON users
    FOR SELECT USING (
        role = 'farmer' 
        AND get_user_role(auth.uid()) = 'retailer'
    );

-- Farmers can view retailer profiles (for when they respond to demand ads)
DROP POLICY IF EXISTS "farmers_view_retailers" ON users;
CREATE POLICY "farmers_view_retailers" ON users
    FOR SELECT USING (
        role = 'retailer' 
        AND get_user_role(auth.uid()) = 'farmer'
    );

-- Verifiers can view all user profiles (needed for verification process)
DROP POLICY IF EXISTS "verifiers_view_all_users" ON users;
CREATE POLICY "verifiers_view_all_users" ON users
    FOR SELECT USING (
        get_user_role(auth.uid()) = 'verifier'
    );

-- Verification message
DO $$
BEGIN
    RAISE NOTICE '✅ User visibility policies updated';
    RAISE NOTICE '   - Users can view their own profiles';
    RAISE NOTICE '   - Retailers can view farmer profiles';
    RAISE NOTICE '   - Farmers can view retailer profiles';
    RAISE NOTICE '   - Verifiers can view all profiles';
END $$;
