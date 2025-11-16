-- Create orders table for payment and order management
-- Run this in your Supabase SQL Editor

-- Create orders table
CREATE TABLE IF NOT EXISTS orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    listing_id UUID NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
    retailer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    farmer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    quantity DECIMAL(10, 2) NOT NULL CHECK (quantity > 0),
    price_per_kg DECIMAL(10, 2) NOT NULL CHECK (price_per_kg > 0),
    total_amount DECIMAL(10, 2) NOT NULL CHECK (total_amount > 0),
    delivery_address TEXT,
    delivery_location JSONB,
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'picked_up', 'in_transit', 'delivered', 'cancelled')),
    payment_status TEXT NOT NULL DEFAULT 'pending' CHECK (payment_status IN ('pending', 'processing', 'completed', 'failed', 'refunded')),
    payment_reference TEXT UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    delivered_at TIMESTAMPTZ,
    farmer_paid_at TIMESTAMPTZ
);

-- Create indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_orders_listing_id ON orders(listing_id);
CREATE INDEX IF NOT EXISTS idx_orders_retailer_id ON orders(retailer_id);
CREATE INDEX IF NOT EXISTS idx_orders_farmer_id ON orders(farmer_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);
CREATE INDEX IF NOT EXISTS idx_orders_payment_status ON orders(payment_status);
CREATE INDEX IF NOT EXISTS idx_orders_payment_reference ON orders(payment_reference);
CREATE INDEX IF NOT EXISTS idx_orders_created_at ON orders(created_at DESC);

-- Enable Row Level Security
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;

-- RLS Policies for orders table

-- Retailers can view their own orders
CREATE POLICY "Retailers can view their own orders"
    ON orders
    FOR SELECT
    USING (
        auth.uid() = retailer_id
    );

-- Farmers can view orders for their listings
CREATE POLICY "Farmers can view orders for their listings"
    ON orders
    FOR SELECT
    USING (
        auth.uid() = farmer_id
    );

-- Verifiers can view all orders (for admin purposes)
CREATE POLICY "Verifiers can view all orders"
    ON orders
    FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM users
            WHERE users.id = auth.uid()
            AND users.role = 'verifier'
        )
    );

-- Retailers can create orders
CREATE POLICY "Retailers can create orders"
    ON orders
    FOR INSERT
    WITH CHECK (
        auth.uid() = retailer_id
        AND EXISTS (
            SELECT 1 FROM users
            WHERE users.id = auth.uid()
            AND users.role = 'retailer'
        )
    );

-- Retailers can update their own pending orders (before payment)
CREATE POLICY "Retailers can update their own pending orders"
    ON orders
    FOR UPDATE
    USING (
        auth.uid() = retailer_id
        AND payment_status = 'pending'
    )
    WITH CHECK (
        auth.uid() = retailer_id
    );

-- Farmers can update order status for their orders
CREATE POLICY "Farmers can update order status"
    ON orders
    FOR UPDATE
    USING (
        auth.uid() = farmer_id
    )
    WITH CHECK (
        auth.uid() = farmer_id
    );

-- Verifiers can update any order (for admin purposes)
CREATE POLICY "Verifiers can update any order"
    ON orders
    FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM users
            WHERE users.id = auth.uid()
            AND users.role = 'verifier'
        )
    );

-- Create trigger to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_orders_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER orders_updated_at_trigger
    BEFORE UPDATE ON orders
    FOR EACH ROW
    EXECUTE FUNCTION update_orders_updated_at();

-- Create trigger to reduce listing quantity when order is confirmed
CREATE OR REPLACE FUNCTION reduce_listing_quantity()
RETURNS TRIGGER AS $$
BEGIN
    -- Only reduce quantity when order moves to confirmed status
    IF NEW.status = 'confirmed' AND (OLD.status IS NULL OR OLD.status != 'confirmed') THEN
        UPDATE listings
        SET quantity = quantity - NEW.quantity,
            updated_at = NOW()
        WHERE id = NEW.listing_id
        AND quantity >= NEW.quantity;
        
        -- Check if update was successful
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Insufficient quantity available for listing %', NEW.listing_id;
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER reduce_listing_quantity_trigger
    AFTER INSERT OR UPDATE ON orders
    FOR EACH ROW
    EXECUTE FUNCTION reduce_listing_quantity();

-- Grant necessary permissions
GRANT SELECT, INSERT, UPDATE ON orders TO authenticated;
GRANT USAGE ON SEQUENCE orders_id_seq TO authenticated;

-- Add comment to table
COMMENT ON TABLE orders IS 'Stores order information for produce purchases with payment tracking';
