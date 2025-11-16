-- Fix: Allow verifiers to update listings (approve/reject)
-- Verifiers need to be able to update listing status, verified_by, verified_at, and rejection_reason

-- Add UPDATE policy for verifiers
DROP POLICY IF EXISTS "listings_verifier_update" ON listings;
CREATE POLICY "listings_verifier_update" ON listings
    FOR UPDATE 
    USING (get_user_role(auth.uid()) = 'verifier')
    WITH CHECK (get_user_role(auth.uid()) = 'verifier');

-- Verification message
DO $$
BEGIN
    RAISE NOTICE '✅ Verifier listing update policy created';
    RAISE NOTICE '   - Verifiers can now update listings to approve/reject them';
END $$;
