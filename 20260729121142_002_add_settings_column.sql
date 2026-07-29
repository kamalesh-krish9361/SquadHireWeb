/*
# Add settings column to profiles

## Overview
Adds a `settings` jsonb column to the `profiles` table to store per-user preferences
(notification toggles, visibility, language, etc.) that persist across sessions.

## Modified Tables
- `profiles` — new `settings` jsonb column with a sensible default object.

## Security
- No policy changes needed; the existing `update_own_profile` policy already covers
  the `settings` column since it's on the same row the user owns.

## Important Notes
1. Uses `IF NOT EXISTS` guard so it's safe to re-run.
2. Default settings object includes: emailNotifications, bookingNotifications,
   reviewNotifications, systemAnnouncements, showOnlineStatus, publicProfile,
   language, and theme.
*/

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'profiles' AND column_name = 'settings'
  ) THEN
    ALTER TABLE profiles
      ADD COLUMN settings jsonb NOT NULL DEFAULT '{
        "emailNotifications": true,
        "bookingNotifications": true,
        "reviewNotifications": true,
        "systemAnnouncements": true,
        "showOnlineStatus": true,
        "publicProfile": true,
        "language": "English",
        "theme": "dark"
      }'::jsonb;
  END IF;
END $$;
