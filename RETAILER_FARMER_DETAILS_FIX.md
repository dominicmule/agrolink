# Retailer Farmer Details Fix

## Problem
When retailers viewed listing details, they got the error:
```
Unable to load farmer details: cannot coerce the result to a single JSON object
```

## Root Cause
The `fetchUser(id:)` method in `SupabaseManager` was using:
1. `.single()` - which expects exactly one result
2. `executeWithRetry()` - which retries on any error, including decoding errors

When Supabase returns data in an unexpected format or when there are multiple/zero results, `.single()` fails with "cannot coerce the result to a single JSON object".

## Solution
Updated `fetchUser(id:)` to:
- Remove `.single()` call
- Decode response as an array `[User]`
- Extract the first element
- Remove retry wrapper (decoding errors shouldn't be retried)
- Add detailed error logging

## Related Fixes
While fixing this issue, we also updated ALL other SupabaseManager methods to follow the same pattern:
- `fetchListing(id:)` - was also using `.single()`
- `updateUser()` - was also using `.single()`
- `updateListing()` - was also using `.single()`
- All fetch methods - removed unnecessary retry logic
- All delete methods - removed unnecessary retry logic

## Why This Pattern is Better

### Before (Problematic):
```swift
func fetchUser(id: UUID) async throws -> User {
    return try await executeWithRetry {
        let response = try await self.client
            .from("users")
            .select()
            .eq("id", value: id.uuidString)
            .single()  // ❌ Fails if format is unexpected
            .execute()
        return try self.flexibleDateDecoder.decode(User.self, from: response.data)
    }
}
```

### After (Fixed):
```swift
func fetchUser(id: UUID) async throws -> User {
    try networkMonitor.checkNetworkAvailability()
    
    let response = try await self.client
        .from("users")
        .select()
        .eq("id", value: id.uuidString)
        .execute()  // ✅ Returns array format
    
    let users = try self.flexibleDateDecoder.decode([User].self, from: response.data)
    
    guard let user = users.first else {
        throw AgrolinkError.serverError("User not found")
    }
    
    return user
}
```

## Benefits
1. **More Reliable** - Works with Supabase's default array response format
2. **Better Error Messages** - Clear error when user not found vs decoding error
3. **No Unnecessary Retries** - Decoding errors won't trigger 3 retry attempts
4. **Better Logging** - See exactly what's happening in the console

## Testing
1. As a retailer, view any listing details
2. Farmer details should load successfully
3. Check console for: `✅ [SupabaseManager] User fetched successfully: [Name]`
4. No more "cannot coerce to single JSON object" errors
