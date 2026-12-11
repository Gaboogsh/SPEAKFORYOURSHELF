# How to Add Supabase to Xcode

## ⚠️ Important: You're Using Supabase, NOT Firebase!

If you see a Firebase dialog in Xcode, **close it**. Your app uses **Supabase**, which is a different service.

---

## ✅ Current Status

**Good News**: Supabase is **already installed** in your project! 

I can see from your `Package.resolved` file that:
- ✅ `supabase-swift` version 2.37.0 is installed
- ✅ All your code already imports and uses Supabase
- ✅ Your database is already connected

You just need to **verify it's properly linked** in Xcode.

---

## 🔧 Step-by-Step: Verify/Add Supabase in Xcode

### Step 1: Open Your Project
1. Open `SFYS.xcodeproj` in Xcode
2. Wait for Xcode to index the project

### Step 2: Check Package Dependencies
1. In Xcode's **Project Navigator** (left sidebar), click on the **blue project icon** at the top (SFYS)
2. Select the **SFYS** project (not the target)
3. Click on the **Package Dependencies** tab
4. You should see:
   ```
   supabase-swift
   https://github.com/supabase-community/supabase-swift
   Version: 2.37.0
   ```

### Step 3: Verify Target Linking
1. Still in the project settings, select the **SFYS** target (under "TARGETS")
2. Go to the **General** tab
3. Scroll down to **"Frameworks, Libraries, and Embedded Content"**
4. Look for `Supabase` in the list
5. It should be set to **"Do Not Embed"** (this is correct for Swift packages)

### Step 4: If Supabase is Missing from Target
If you don't see `Supabase` in the frameworks list:

1. Go to **File** → **Add Package Dependencies...**
2. In the search bar, paste:
   ```
   https://github.com/supabase-community/supabase-swift
   ```
3. Click **Add Package**
4. Select **"Up to Next Major Version"** with version **2.37.0** or latest
5. Make sure **SFYS** target is checked
6. Click **Add Package**

### Step 5: Resolve Package Versions (If Needed)
If packages seem out of sync:

1. Go to **File** → **Packages** → **Resolve Package Versions**
2. Wait for Xcode to download/resolve packages
3. You should see a checkmark when done

### Step 6: Build and Test
1. Press **Cmd+B** to build the project
2. Check the build log for any errors
3. If you see import errors like "No such module 'Supabase'":
   - Clean build folder: **Product** → **Clean Build Folder** (Shift+Cmd+K)
   - Build again: **Cmd+B**

---

## 🎯 Quick Verification Checklist

- [ ] Supabase package appears in Package Dependencies
- [ ] Supabase appears in target's Frameworks list
- [ ] Project builds without errors (Cmd+B)
- [ ] No "No such module 'Supabase'" errors
- [ ] App runs successfully (Cmd+R)

---

## 🐛 Troubleshooting

### Error: "No such module 'Supabase'"

**Solution 1**: Clean and rebuild
1. **Product** → **Clean Build Folder** (Shift+Cmd+K)
2. **Product** → **Build** (Cmd+B)

**Solution 2**: Re-add the package
1. Remove Supabase from Package Dependencies (right-click → Remove)
2. Follow Step 4 above to re-add it

**Solution 3**: Check target membership
1. Select a file that imports Supabase (e.g., `SupabaseClient.swift`)
2. In the right sidebar, check **Target Membership**
3. Make sure **SFYS** is checked

### Error: "Package resolution failed"

**Solution**:
1. Go to **File** → **Packages** → **Reset Package Caches**
2. Then **File** → **Packages** → **Resolve Package Versions**
3. Wait for completion

### Build Errors Related to Supabase

**Solution**:
1. Check that you're using the correct import: `import Supabase`
2. Verify your Xcode version supports Swift 5.9+ (required for Supabase SDK)
3. Update Xcode if needed

---

## 📋 What You Should See

### In Package Dependencies:
```
supabase-swift
https://github.com/supabase-community/supabase-swift
Version: 2.37.0
Status: ✅ Resolved
```

### In Frameworks, Libraries, and Embedded Content:
```
Supabase
Do Not Embed
```

### In Your Code:
```swift
import Supabase  // ✅ Should work without errors
```

---

## ✅ Success Indicators

When Supabase is properly set up:
1. ✅ Project builds without errors
2. ✅ No red errors in code editor
3. ✅ App runs and connects to Supabase
4. ✅ Console shows: `[SUPABASE] ✅ Initialized with URL: ...`

---

## 🚀 Next Steps After Setup

Once Supabase is verified:
1. Test authentication (sign up/sign in)
2. Test book discovery
3. Test adding books to library
4. Test community features

---

## 📞 Need Help?

If you're still having issues:
1. Check the build log for specific error messages
2. Verify your Xcode version (should be 15.0+)
3. Check that your Mac has internet (for package downloads)
4. Try restarting Xcode

---

**Remember**: Your app is already configured to use Supabase. You just need to make sure Xcode has the package properly linked! 🎉

