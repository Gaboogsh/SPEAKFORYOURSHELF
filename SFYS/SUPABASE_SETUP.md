# Supabase Configuration Guide

## Quick Setup

Your SFYS app uses Supabase for backend services (authentication, database, storage). To get started:

### 1. Get Your Supabase Credentials

1. Go to [supabase.com](https://supabase.com) and sign in
2. Create a new project or select an existing one
3. Go to **Settings** → **API**
4. Copy your:
   - **Project URL** (e.g., `https://xxxxx.supabase.co`)
   - **anon/public key** (starts with `eyJ...`)

### 2. Configure in Xcode

#### Option A: Environment Variables (Recommended for Development)

1. In Xcode, go to **Product** → **Scheme** → **Edit Scheme**
2. Select **Run** → **Arguments**
3. Under **Environment Variables**, add:
   - `SUPABASE_URL` = `https://your-project-id.supabase.co`
   - `SUPABASE_ANON_KEY` = `your-anon-key-here`

#### Option B: Info.plist (For Production)

1. Open `Info.plist` in your project
2. Add these keys:
   - `SUPABASE_URL` (String) = `https://your-project-id.supabase.co`
   - `SUPABASE_ANON_KEY` (String) = `your-anon-key-here`

### 3. Database Schema

Your app expects these tables in Supabase:

- `profiles` - User profiles
- `books` - Book catalog
- `user_books` - User's personal library
- `community_posts` - Community posts
- `comments` - Post comments
- `post_likes` - Post likes
- `cart_items` - Shopping cart
- `orders` - Purchase orders
- `order_items` - Order line items
- `saved_quotes` - User's saved quotes

### 4. Required Supabase Functions

The app uses these RPC functions:
- `get_random_posts` - Fetch random community posts
- `get_post_comments` - Get comments for a post
- `get_posts_with_stats` - Get posts with like/comment counts

### 5. Row Level Security (RLS)

Make sure RLS policies are set up for:
- Users can only read/write their own data
- Public read access for books and community posts
- Authenticated users can create posts and comments

### 6. Test Connection

Once configured, the app will:
- Automatically detect if Supabase is available
- Fall back to mock data if connection fails
- Log connection status in console with `[SUPABASE]` prefix

## Troubleshooting

### App shows "Using placeholder API key"
- Check that your environment variables or Info.plist values are set correctly
- Verify the keys match exactly (no extra spaces)

### Authentication fails
- Check that Supabase Auth is enabled in your project
- Verify email/password auth is enabled
- Check RLS policies for the `profiles` table

### Database queries fail
- Verify all required tables exist
- Check RLS policies allow the operations
- Check console logs for specific error messages

### Mock data is being used
- The app automatically falls back to mock data if Supabase is unavailable
- Check console for `[DATA_SERVICE]` messages
- Verify network connectivity
- Check Supabase project status

## Development vs Production

- **Development**: Use environment variables (Option A)
- **Production**: Use Info.plist or secure key management (Option B)
- **Never commit** your Supabase keys to version control!

