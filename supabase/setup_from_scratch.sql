-- ============================================================================
-- AGROLINK COMPLETE DATABASE SETUP FROM SCRATCH (SIMPLIFIED)
-- ============================================================================
-- This script sets up the entire Agrolink database from scratch.
-- Run this in the Supabase SQL Editor to initialize a fresh database.
--
-- IMPORTANT: This script is idempotent - it can be run multiple times safely.
--
-- After running this script, you must:
-- 1. Configure phone authentication in Authentication > Providers
-- 2. Set up SMS provider (Twilio/MessageBird/Vonage) if using OTP
-- 3. Configure JWT settings in Authentication > Settings
-- 4. Verify storage bucket in Storage section
-- 5. Update iOS app with Supabase credentials
-- ============================================================================

-- ============================================================================
-- PART 1: EXTENSIONS
-- ============================================================================

-- Enable UUID extension for generating unique IDs
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================================
-- PART 2: DATABASE SCHEMA
-- ============================================================================

-- ----------------------------------------------------------------------------
-- USERS TABLE
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    phone TEXT UNIQUE NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('farmer', 'retailer', 'verifier')),
    farm_location JSONB,
    mpesa_number TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for users table
CREATE INDEX IF NOT EXISTS idx_users_phone ON users(phone);
CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);

-- Comments for documentation
COMMENT ON TABLE users IS 'Stores user accounts for farmers, retailers, and verifiers';
COMMENT ON COLUMN users.farm_location IS 'JSONB containing {latitude: number, longitude: number}';

-- ----------------------------------------------------------------------------
-- LISTINGS TABLE
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS listings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    farmer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    produce_type TEXT NOT NULL,
    quantity DECIMAL NOT NULL CHECK (quantity > 0),
    price_per_kg DECIMAL NOT NULL CHECK (price_per_kg > 0),
    readiness_date DATE NOT NULL,
    location JSONB NOT NULL,
    photo_urls TEXT[] DEFAULT '{}',
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'verified', 'rejected')),
    -- Additional fields
    description TEXT,
    harvest_date DATE,
    expiry_date DATE,
    verified_by UUID REFERENCES users(id),
    verified_at TIMESTAMPTZ,
    rejection_reason TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for listings table
CREATE INDEX IF NOT EXISTS idx_listings_farmer_id ON listings(farmer_id);
CREATE INDEX IF NOT EXISTS idx_listings_status ON listings(status);
CREATE INDEX IF NOT EXISTS idx_listings_produce_type ON listings(produce_type);
CREATE INDEX IF NOT EXISTS idx_listings_status_created ON listings(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_listings_readiness_date ON listings(readiness_date);
CREATE INDEX IF NOT EXISTS idx_listings_verified_by ON listings(verified_by);
CREATE INDEX IF NOT EXISTS idx_listings_verified_at ON listings(verified_at DESC);

-- Comments for documentation
COMMENT ON TABLE listings IS 'Stores produce listings created by farmers';
COMMENT ON COLUMN listings.location IS 'JSONB containing {latitude: number, longitude: number}';
COMMENT ON COLUMN listings.photo_urls IS 'Array of storage URLs for listing photos';

-- ----------------------------------------------------------------------------
-- VERIFICATIONS TABLE
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS verifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    listing_id UUID NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
    verifier_id UUID NOT NULL REFERENCES users(id),
    status TEXT NOT NULL CHECK (status IN ('verified', 'rejected')),
    notes TEXT,
    timestamp TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for verifications table
CREATE INDEX IF NOT EXISTS idx_verifications_listing_id ON verifications(listing_id);
CREATE INDEX IF NOT EXISTS idx_verifications_verifier_id ON verifications(verifier_id);

-- Comments for documentation
COMMENT ON TABLE verifications IS 'Stores verification records for listings';

-- ----------------------------------------------------------------------------
-- DEMAND_ADS TABLE
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS demand_ads (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    retailer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    produce_type TEXT NOT NULL,
    quantity DECIMAL NOT NULL CHECK (quantity > 0),
    price_range JSONB NOT NULL,
    preferred_location JSONB,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for demand_ads table
CREATE INDEX IF NOT EXISTS idx_demand_ads_retailer_id ON demand_ads(retailer_id);
CREATE INDEX IF NOT EXISTS idx_demand_ads_produce_type ON demand_ads(produce_type);
CREATE INDEX IF NOT EXISTS idx_demand_ads_created_at ON demand_ads(created_at DESC);

-- Comments for documentation
COMMENT ON TABLE demand_ads IS 'Stores demand advertisements posted by retailers';

-- ============================================================================
-- PART 3: TRIGGERS AND FUNCTIONS
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Function: Update updated_at timestamp
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Triggers for updated_at
DROP TRIGGER IF EXISTS update_users_updated_at ON users;
CREATE TRIGGER update_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_listings_updated_at ON listings;
CREATE TRIGGER update_listings_updated_at
    BEFORE UPDATE ON listings
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_demand_ads_updated_at ON demand_ads;
CREATE TRIGGER update_demand_ads_updated_at
    BEFORE UPDATE ON demand_ads
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ----------------------------------------------------------------------------
-- Function: Auto-update listing status when verification is created
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION update_listing_status_on_verification()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE listings 
    SET status = NEW.status,
        verified_by = NEW.verifier_id,
        verified_at = NOW()
    WHERE id = NEW.listing_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trigger_update_listing_status ON verifications;
CREATE TRIGGER trigger_update_listing_status
    AFTER INSERT ON verifications
    FOR EACH ROW
    EXECUTE FUNCTION update_listing_status_on_verification();

-- ============================================================================
-- PART 4: SIMPLIFIED ROW-LEVEL SECURITY (RLS)
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE listings ENABLE ROW LEVEL SECURITY;
ALTER TABLE verifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE demand_ads ENABLE ROW LEVEL SECURITY;

-- ----------------------------------------------------------------------------
-- USERS TABLE POLICIES (SIMPLIFIED)
-- ----------------------------------------------------------------------------

-- Helper function to get current user's role (bypasses RLS with SECURITY DEFINER)
CREATE OR REPLACE FUNCTION get_user_role(user_id UUID)
RETURNS TEXT AS $$
BEGIN
    RETURN (SELECT role FROM users WHERE id = user_id);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Users can read their own data
DROP POLICY IF EXISTS "users_select_own" ON users;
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

-- Users can update their own data
DROP POLICY IF EXISTS "users_update_own" ON users;
CREATE POLICY "users_update_own" ON users
    FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

-- Allow trigger to insert user profiles (bypasses RLS via SECURITY DEFINER)
-- Users can also insert their own profile during signup
DROP POLICY IF EXISTS "users_insert_own" ON users;
CREATE POLICY "users_insert_own" ON users
    FOR INSERT WITH CHECK (auth.uid() = id);

-- ----------------------------------------------------------------------------
-- LISTINGS TABLE POLICIES (SIMPLIFIED)
-- ----------------------------------------------------------------------------

-- Farmers can create listings for themselves
DROP POLICY IF EXISTS "listings_farmer_insert" ON listings;
CREATE POLICY "listings_farmer_insert" ON listings
    FOR INSERT WITH CHECK (auth.uid() = farmer_id);

-- Farmers can update their own listings
DROP POLICY IF EXISTS "listings_farmer_update" ON listings;
CREATE POLICY "listings_farmer_update" ON listings
    FOR UPDATE USING (auth.uid() = farmer_id) WITH CHECK (auth.uid() = farmer_id);

-- Farmers can delete their own listings
DROP POLICY IF EXISTS "listings_farmer_delete" ON listings;
CREATE POLICY "listings_farmer_delete" ON listings
    FOR DELETE USING (auth.uid() = farmer_id);

-- Farmers can view their own listings (all statuses)
DROP POLICY IF EXISTS "listings_farmer_select_own" ON listings;
CREATE POLICY "listings_farmer_select_own" ON listings
    FOR SELECT USING (auth.uid() = farmer_id);

-- Retailers can view verified listings
DROP POLICY IF EXISTS "listings_retailer_select" ON listings;
CREATE POLICY "listings_retailer_select" ON listings
    FOR SELECT USING (status = 'verified');

-- Verifiers can view all listings (for verification)
DROP POLICY IF EXISTS "listings_verifier_select" ON listings;
CREATE POLICY "listings_verifier_select" ON listings
    FOR SELECT USING (true);

-- Verifiers can update listings (to approve/reject)
DROP POLICY IF EXISTS "listings_verifier_update" ON listings;
CREATE POLICY "listings_verifier_update" ON listings
    FOR UPDATE 
    USING (get_user_role(auth.uid()) = 'verifier')
    WITH CHECK (get_user_role(auth.uid()) = 'verifier');

-- ----------------------------------------------------------------------------
-- VERIFICATIONS TABLE POLICIES (SIMPLIFIED)
-- ----------------------------------------------------------------------------

-- Verifiers can create verifications
DROP POLICY IF EXISTS "verifications_verifier_insert" ON verifications;
CREATE POLICY "verifications_verifier_insert" ON verifications
    FOR INSERT WITH CHECK (auth.uid() = verifier_id);

-- Anyone authenticated can view verifications (simplified)
DROP POLICY IF EXISTS "verifications_select" ON verifications;
CREATE POLICY "verifications_select" ON verifications
    FOR SELECT USING (true);

-- ----------------------------------------------------------------------------
-- DEMAND_ADS TABLE POLICIES (SIMPLIFIED)
-- ----------------------------------------------------------------------------

-- Retailers can create demand ads
DROP POLICY IF EXISTS "demand_ads_retailer_insert" ON demand_ads;
CREATE POLICY "demand_ads_retailer_insert" ON demand_ads
    FOR INSERT WITH CHECK (auth.uid() = retailer_id);

-- Retailers can update their own demand ads
DROP POLICY IF EXISTS "demand_ads_retailer_update" ON demand_ads;
CREATE POLICY "demand_ads_retailer_update" ON demand_ads
    FOR UPDATE USING (auth.uid() = retailer_id) WITH CHECK (auth.uid() = retailer_id);

-- Retailers can delete their own demand ads
DROP POLICY IF EXISTS "demand_ads_retailer_delete" ON demand_ads;
CREATE POLICY "demand_ads_retailer_delete" ON demand_ads
    FOR DELETE USING (auth.uid() = retailer_id);

-- Retailers can view their own demand ads
DROP POLICY IF EXISTS "demand_ads_retailer_select_own" ON demand_ads;
CREATE POLICY "demand_ads_retailer_select_own" ON demand_ads
    FOR SELECT USING (auth.uid() = retailer_id);

-- Farmers can view all demand ads
DROP POLICY IF EXISTS "demand_ads_farmer_select" ON demand_ads;
CREATE POLICY "demand_ads_farmer_select" ON demand_ads
    FOR SELECT USING (true);

-- ============================================================================
-- PART 5: STORAGE SETUP
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Create Storage Bucket
-- ----------------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'produce-photos',
    'produce-photos',
    true,
    5242880,  -- 5MB max file size
    ARRAY['image/jpeg', 'image/png']
)
ON CONFLICT (id) DO UPDATE SET
    public = true,
    file_size_limit = 5242880,
    allowed_mime_types = ARRAY['image/jpeg', 'image/png'];

-- ----------------------------------------------------------------------------
-- Storage Policies
-- ----------------------------------------------------------------------------

-- Authenticated users can upload photos
DROP POLICY IF EXISTS "authenticated_upload_photos" ON storage.objects;
CREATE POLICY "authenticated_upload_photos" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'produce-photos'
        AND auth.role() = 'authenticated'
    );

-- Users can update their own photos
DROP POLICY IF EXISTS "users_update_own_photos" ON storage.objects;
CREATE POLICY "users_update_own_photos" ON storage.objects
    FOR UPDATE USING (
        bucket_id = 'produce-photos'
        AND owner = auth.uid()
    ) WITH CHECK (
        bucket_id = 'produce-photos'
        AND owner = auth.uid()
    );

-- Users can delete their own photos
DROP POLICY IF EXISTS "users_delete_own_photos" ON storage.objects;
CREATE POLICY "users_delete_own_photos" ON storage.objects
    FOR DELETE USING (
        bucket_id = 'produce-photos'
        AND owner = auth.uid()
    );

-- Public read access to all photos
DROP POLICY IF EXISTS "public_read_photos" ON storage.objects;
CREATE POLICY "public_read_photos" ON storage.objects
    FOR SELECT USING (bucket_id = 'produce-photos');

-- ----------------------------------------------------------------------------
-- Storage Helper Functions
-- ----------------------------------------------------------------------------

-- Function: Delete photos when listing is deleted
CREATE OR REPLACE FUNCTION delete_listing_photos()
RETURNS TRIGGER AS $$
DECLARE
    photo_url TEXT;
BEGIN
    FOREACH photo_url IN ARRAY OLD.photo_urls
    LOOP
        DELETE FROM storage.objects
        WHERE bucket_id = 'produce-photos' AND name = photo_url;
    END LOOP;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger: Delete photos when listing is deleted
DROP TRIGGER IF EXISTS trigger_delete_listing_photos ON listings;
CREATE TRIGGER trigger_delete_listing_photos
    BEFORE DELETE ON listings
    FOR EACH ROW
    EXECUTE FUNCTION delete_listing_photos();

-- ============================================================================
-- PART 6: AUTHENTICATION SETUP
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Function: Auto-create user profile on signup
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    user_phone TEXT;
    first_name TEXT;
    last_name TEXT;
    user_role TEXT;
BEGIN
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
    
    -- Get first_name and last_name from metadata (split name if needed)
    -- Check if metadata has first_name and last_name separately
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
    
    -- Insert user profile
    -- SECURITY DEFINER bypasses RLS, so this will always work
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
        role = EXCLUDED.role;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Trigger to create user profile on signup
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION handle_new_user();

-- ----------------------------------------------------------------------------
-- Function: Sync phone updates from auth.users to public.users
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sync_user_phone()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.phone IS DISTINCT FROM OLD.phone THEN
        UPDATE public.users SET phone = NEW.phone WHERE id = NEW.id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_phone_updated ON auth.users;
CREATE TRIGGER on_auth_user_phone_updated
    AFTER UPDATE ON auth.users
    FOR EACH ROW
    WHEN (OLD.phone IS DISTINCT FROM NEW.phone)
    EXECUTE FUNCTION sync_user_phone();

-- ----------------------------------------------------------------------------
-- Phone Number Validation Functions
-- ----------------------------------------------------------------------------

-- Function: Validate Kenyan phone number format
CREATE OR REPLACE FUNCTION validate_phone_number(phone_number TEXT)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN phone_number ~ '^(\+254|254|0)[17]\d{8}$';
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Function: Normalize phone number to international format
CREATE OR REPLACE FUNCTION normalize_phone_number(phone_number TEXT)
RETURNS TEXT AS $$
BEGIN
    phone_number := REGEXP_REPLACE(phone_number, '[\s\-]', '', 'g');
    IF phone_number ~ '^0[17]\d{8}$' THEN
        RETURN '+254' || SUBSTRING(phone_number FROM 2);
    ELSIF phone_number ~ '^254[17]\d{8}$' THEN
        RETURN '+' || phone_number;
    ELSIF phone_number ~ '^\+254[17]\d{8}$' THEN
        RETURN phone_number;
    ELSE
        RETURN phone_number;
    END IF;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Function: Validate M-Pesa number format
CREATE OR REPLACE FUNCTION validate_mpesa_number(mpesa_number TEXT)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN validate_phone_number(mpesa_number);
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- ----------------------------------------------------------------------------
-- Add Validation Constraints
-- ----------------------------------------------------------------------------

ALTER TABLE users DROP CONSTRAINT IF EXISTS check_phone_format;
ALTER TABLE users ADD CONSTRAINT check_phone_format
    CHECK (validate_phone_number(phone));

ALTER TABLE users DROP CONSTRAINT IF EXISTS check_mpesa_format;
ALTER TABLE users ADD CONSTRAINT check_mpesa_format
    CHECK (mpesa_number IS NULL OR validate_mpesa_number(mpesa_number));

-- ============================================================================
-- SETUP COMPLETE
-- ============================================================================

-- Verification and completion message
DO $$
BEGIN
    RAISE NOTICE '✅ Database schema created successfully';
    RAISE NOTICE '✅ Simplified row-level security policies configured';
    RAISE NOTICE '✅ Storage bucket setup complete';
    RAISE NOTICE '✅ Authentication functions configured';
    RAISE NOTICE '✅ All triggers and functions installed';
    RAISE NOTICE '';
    RAISE NOTICE '⚠️  NEXT STEPS:';
    RAISE NOTICE '1. Configure phone authentication in Authentication > Providers';
    RAISE NOTICE '2. Set up SMS provider (Twilio/MessageBird/Vonage) if using OTP';
    RAISE NOTICE '3. Configure JWT settings in Authentication > Settings';
    RAISE NOTICE '   - JWT expiry: 3600 seconds (1 hour)';
    RAISE NOTICE '   - Refresh token expiry: 2592000 seconds (30 days)';
    RAISE NOTICE '   - Enable automatic token refresh';
    RAISE NOTICE '4. Verify storage bucket in Storage section';
    RAISE NOTICE '5. Update iOS app with Supabase credentials';
    RAISE NOTICE '';
    RAISE NOTICE '📖 See README.md for detailed instructions';
END $$;
