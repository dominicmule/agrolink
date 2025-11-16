# Listing Decoding Debug Guide

## Issue
Listings are being saved to the database successfully, but when fetching them, we get:
```
❌ [SupabaseManager] Operation failed after 3 attempts: The data couldn't be read because it isn't in the correct format.
```

## What We've Done
1. Removed retry logic from INSERT operations (they were causing duplicate key errors)
2. Changed from `.single()` to array decoding for inserts
3. Added detailed logging to see raw responses

## Next Steps

### 1. Check the Console Logs
When you run the app now, you should see detailed logs like:
- `📦 [SupabaseManager] Fetch listings raw response: ...`
- Detailed decoding error messages showing which field is causing the issue

### 2. Common Issues to Check

#### Date Format Mismatch
The database might be returning dates in a format the decoder doesn't recognize.

#### Location Field Format
The `location` field is stored as JSONB with `{latitude: number, longitude: number}`.
Make sure the database is returning it in this exact format.

#### Null Values
Check if any required fields in `ProduceListing` are coming back as null from the database.

### 3. Manual Database Check
Run this query in Supabase SQL Editor to see the actual data:
```sql
SELECT * FROM listings LIMIT 1;
```

Compare the returned JSON structure with the `ProduceListing` model.

### 4. Test with a Simple Query
Try fetching just the ID and produce_type first:
```swift
let response = try await self.client
    .from("listings")
    .select("id, produce_type")
    .limit(1)
    .execute()
```

If this works, gradually add more fields to identify which one is causing the issue.

## Expected Database Schema
```
location: JSONB containing {latitude: number, longitude: number}
photo_urls: TEXT[] (array of strings)
status: TEXT ('pending', 'verified', 'rejected')
created_at: TIMESTAMPTZ
updated_at: TIMESTAMPTZ
harvest_date: DATE
expiry_date: DATE
readiness_date: DATE
```

## Swift Model
```swift
struct ProduceListing {
    let location: GPSCoordinate  // {latitude: Double, longitude: Double}
    var photoUrls: [String]
    var status: VerificationStatus  // enum: pending, verified, rejected
    let createdAt: Date
    var updatedAt: Date
    var harvestDate: Date
    var expiryDate: Date
    var readinessDate: Date
}
```
