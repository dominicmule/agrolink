# Listing Creation & Fetching Fix

## Problems Identified

### 1. Duplicate Key Error on Listing Creation
**Symptom:** Listing was being saved successfully, but the app showed an error and allowed duplicate submissions.

**Root Cause:** 
- `createListing()` was wrapped in `executeWithRetry()` which retries failed operations 3 times
- First attempt succeeded and created the listing
- Retry attempts failed with "duplicate key value violates unique constraint" because the listing already existed
- Error response couldn't be decoded as a `ProduceListing` object

**Fix:**
- Removed retry logic from all INSERT operations (`createListing`, `createVerification`, `createDemandAd`)
- INSERT operations have side effects and should not be retried automatically
- Kept network availability check before attempting the operation

### 2. Decoding Error with `.single()`
**Symptom:** "The data couldn't be read because it isn't in the correct format"

**Root Cause:**
- Used `.single()` on insert operations expecting a single object response
- Supabase returns arrays by default, even for single inserts
- When `.single()` encounters an error response or unexpected format, it fails to decode

**Fix:**
- Removed `.single()` from insert operations
- Decode response as an array `[ProduceListing]` and extract the first element
- Added better error handling and logging

### 3. Date Format Decoding Issues
**Symptom:** Listings couldn't be fetched - decoding errors on date fields

**Root Cause:**
- Database has three types of date fields:
  - `TIMESTAMPTZ` (created_at, updated_at, verified_at) - returns ISO8601 with timezone
  - `DATE` (harvest_date, expiry_date, readiness_date) - returns date-only format "yyyy-MM-dd"
- Original decoder only handled timestamp formats, not date-only format

**Fix:**
- Enhanced `flexibleDateDecoder` to handle multiple date formats:
  - ISO8601 with fractional seconds: "2024-11-16T10:30:45.123Z"
  - ISO8601 without fractional seconds: "2024-11-16T10:30:45Z"
  - Date-only format: "2024-11-16" (for DATE fields)
  - Timestamp format: "2024-11-16 10:30:45"
  - Timestamp with timezone: "2024-11-16 10:30:45+00"

### 4. Fetch Operations Using Retry Logic
**Symptom:** Multiple retry attempts on app load causing delays

**Root Cause:**
- Fetch operations were using `executeWithRetry()` which is good for transient network errors
- But when there's a decoding error (not a network error), retrying doesn't help

**Fix:**
- Removed retry wrapper from fetch operations
- Added direct network availability check
- Added detailed error logging to identify decoding issues
- Kept retry logic only for truly idempotent operations where it makes sense

## Changes Made

### SupabaseManager.swift

**All methods have been updated to:**
- Remove `executeWithRetry()` wrapper (it was causing issues with decoding errors)
- Remove `.single()` calls (Supabase returns arrays by default)
- Decode responses as arrays and extract first element when needed
- Add direct network availability checks
- Add detailed error logging

**Specific methods updated:**

1. **Enhanced Date Decoder** - Now handles both TIMESTAMPTZ and DATE formats
2. **createListing()** - No retry, decode as array, detailed error logging
3. **createVerification()** - No retry, decode as array
4. **createDemandAd()** - No retry, decode as array
5. **fetchListings()** - No retry, detailed error logging with raw response output
6. **fetchListings(farmerId:)** - No retry, detailed error logging
7. **fetchListing(id:)** - No retry, decode as array
8. **fetchUser(id:)** - No retry, decode as array (fixes "cannot coerce to single JSON object" error)
9. **updateUser()** - No retry, decode as array
10. **updateListing()** - No retry, decode as array
11. **deleteListing()** - No retry, better error handling
12. **fetchVerifications()** - No retry, better error handling
13. **deletePhoto()** - No retry, better error handling
14. **fetchDemandAds()** - No retry, better error handling

## Testing Steps

1. **Create a Listing**
   - Should succeed on first attempt
   - Should show success message
   - Should not allow duplicate submission
   - Check console for: `✅ [SupabaseManager] Listing created successfully`

2. **View Listings**
   - Should load without errors
   - Check console for: `✅ [SupabaseManager] Fetched X listings`
   - If errors occur, check the raw response output in console

3. **Check for Errors**
   - No more "duplicate key" errors
   - No more "data couldn't be read" errors
   - If decoding errors occur, console will show which field is problematic

## Debug Tools Created

1. **LISTING_DECODING_DEBUG.md** - Guide for debugging decoding issues
2. **supabase/debug_listings.sql** - SQL queries to inspect database data format

## What to Watch For

- Console logs starting with `📦 [SupabaseManager]` show raw responses
- Console logs starting with `❌ [SupabaseManager]` show detailed error information
- If you see decoding errors, they now include which key/field is causing the issue

## If Issues Persist

1. Run the SQL queries in `supabase/debug_listings.sql` to see actual database format
2. Check console logs for raw response data
3. Compare database JSON structure with Swift model structure
4. Look for NULL values in required fields
5. Verify location field is stored as `{latitude: number, longitude: number}`
