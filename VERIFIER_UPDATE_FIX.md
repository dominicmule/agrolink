# Verifier Update Listing Fix

## Problem
When verifiers tried to approve or reject listings, they got the error:
```
❌ [SupabaseManager] Update listing error: serverError("No listing returned from update")
❌ [VerifierFeature] Error approving listing: serverError("No listing returned from update")
```

## Root Cause
The RLS (Row-Level Security) policies on the `listings` table allowed verifiers to:
- **SELECT** all listings (view them)
- But **NOT UPDATE** listings

When `updateListing()` runs, it does:
1. UPDATE the listing (this was blocked by RLS)
2. SELECT the updated listing to return it (this would work if step 1 succeeded)

Since verifiers couldn't update listings, the query returned an empty array `[]`, causing the "No listing returned from update" error.

## Solution
Added an UPDATE policy for verifiers:

```sql
CREATE POLICY "listings_verifier_update" ON listings
    FOR UPDATE 
    USING (get_user_role(auth.uid()) = 'verifier')
    WITH CHECK (get_user_role(auth.uid()) = 'verifier');
```

This policy allows verifiers to:
- Update any listing (USING clause)
- The updated listing can have any values (WITH CHECK clause)

## How to Apply the Fix

### Option 1: Quick Fix (Recommended)
Run the dedicated fix script in Supabase SQL Editor:
```sql
-- Run this file in Supabase SQL Editor
supabase/fix_verifier_update_listings.sql
```

### Option 2: Full Reset
If you want to reset the entire database with all updated policies:
```sql
-- Run this file in Supabase SQL Editor
supabase/setup_from_scratch.sql
```

## What Verifiers Can Now Do

### Before (Blocked):
- ❌ Approve listings (update status to 'verified')
- ❌ Reject listings (update status to 'rejected')
- ❌ Update verified_by, verified_at fields
- ❌ Update rejection_reason field

### After (Allowed):
- ✅ Approve listings (update status to 'verified')
- ✅ Reject listings (update status to 'rejected')
- ✅ Update verified_by, verified_at fields
- ✅ Update rejection_reason field
- ✅ View all listings (already worked)

## Security Considerations

### What's Protected
- Farmers can still only update their own listings
- Retailers cannot update any listings
- Verifiers can update any listing (this is intentional for their role)

### Why This is Safe
- Verifiers are trusted users whose role is to approve/reject listings
- The verification process creates an audit trail in the `verifications` table
- The trigger `trigger_update_listing_status` automatically updates listing status when a verification is created
- Verifiers are authenticated users with a specific role

## Testing

### Test as Verifier
1. Log in as a verifier
2. View pending listings
3. Select a listing
4. Click "Approve" or "Reject"
5. The listing should update successfully
6. Check console for: `✅ [VerifierFeature] Listing approved: [ID]`

### Expected Console Output
```
🔍 [SupabaseManager] Updating listing: 3FCD4483-F834-4B27-A7B7-D5CAD7B02335
✅ [SupabaseManager] Listing updated successfully
✅ [VerifierFeature] Listing approved: 3FCD4483-F834-4B27-A7B7-D5CAD7B02335
```

## Related Policies

The complete set of listing policies now includes:

1. **Farmers**:
   - INSERT their own listings
   - UPDATE their own listings
   - DELETE their own listings
   - SELECT their own listings (all statuses)

2. **Retailers**:
   - SELECT verified listings only

3. **Verifiers**:
   - SELECT all listings (any status)
   - UPDATE any listing (to approve/reject)

## Files Modified
1. `supabase/fix_verifier_update_listings.sql` - Quick fix script (NEW)
2. `supabase/setup_from_scratch.sql` - Updated with verifier update policy
3. `VERIFIER_UPDATE_FIX.md` - This documentation (NEW)

## Verification Workflow

The complete verification workflow now works as follows:

1. Farmer creates a listing (status: 'pending')
2. Verifier views pending listings
3. Verifier approves/rejects:
   - Creates a `Verification` record
   - Updates the `Listing` status
   - Trigger automatically updates verified_by and verified_at
4. Farmers see their listing status updated
5. Retailers can now see verified listings in marketplace
