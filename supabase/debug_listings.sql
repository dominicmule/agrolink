-- Debug query to check listing data format
-- Run this in Supabase SQL Editor to see what's actually in the database

-- Check if there are any listings
SELECT COUNT(*) as total_listings FROM listings;

-- View the first listing with all fields
SELECT 
    id,
    farmer_id,
    produce_type,
    quantity,
    price_per_kg,
    description,
    harvest_date,
    expiry_date,
    readiness_date,
    location,
    photo_urls,
    status,
    created_at,
    updated_at,
    verified_by,
    verified_at,
    rejection_reason
FROM listings 
LIMIT 1;

-- Check the data types of location field
SELECT 
    id,
    produce_type,
    jsonb_typeof(location) as location_type,
    location,
    location->>'latitude' as lat,
    location->>'longitude' as lng
FROM listings 
LIMIT 3;

-- Check for any NULL values in required fields
SELECT 
    id,
    CASE WHEN farmer_id IS NULL THEN 'NULL farmer_id' END as null_check_1,
    CASE WHEN produce_type IS NULL THEN 'NULL produce_type' END as null_check_2,
    CASE WHEN quantity IS NULL THEN 'NULL quantity' END as null_check_3,
    CASE WHEN price_per_kg IS NULL THEN 'NULL price_per_kg' END as null_check_4,
    CASE WHEN location IS NULL THEN 'NULL location' END as null_check_5,
    CASE WHEN status IS NULL THEN 'NULL status' END as null_check_6,
    CASE WHEN created_at IS NULL THEN 'NULL created_at' END as null_check_7,
    CASE WHEN updated_at IS NULL THEN 'NULL updated_at' END as null_check_8,
    CASE WHEN harvest_date IS NULL THEN 'NULL harvest_date' END as null_check_9,
    CASE WHEN expiry_date IS NULL THEN 'NULL expiry_date' END as null_check_10,
    CASE WHEN readiness_date IS NULL THEN 'NULL readiness_date' END as null_check_11
FROM listings;

-- Check photo_urls array format
SELECT 
    id,
    produce_type,
    array_length(photo_urls, 1) as photo_count,
    photo_urls
FROM listings
LIMIT 3;
