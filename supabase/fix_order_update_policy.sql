-- Fix RLS policy to allow retailers to update their orders
-- This allows updating payment_reference and payment_status

-- Drop the old restrictive policy
DROP POLICY IF EXISTS "Retailers can update their own pending orders" ON orders;

-- Create new policy that allows retailers to update their own orders
CREATE POLICY "Retailers can update their own orders"
    ON orders
    FOR UPDATE
    USING (
        auth.uid() = retailer_id
    )
    WITH CHECK (
        auth.uid() = retailer_id
    );
