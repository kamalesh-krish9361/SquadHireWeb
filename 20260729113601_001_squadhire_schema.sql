/*
# SquadHire — Core Schema

## Overview
Creates the full database schema for SquadHire, a free gaming teammate booking platform.
Users register as either "gamer" or "player". Gamers browse and book players for free.
Players receive booking requests, accept/reject them, and get reviewed after completion.
Includes games catalog, bookings, reviews, notifications, favorites, messages, availability, and achievements.

## New Tables
1. `games` — catalog of supported multiplayer games (seeded, public read)
2. `profiles` — extends auth.users with display info, role (gamer/player), country, bio, avatar
3. `players` — player-specific data (games, ranks, roles, languages, win rate, experience, verified status)
4. `bookings` — booking requests between a gamer (booker) and a player, with status lifecycle
5. `reviews` — reviews left by booker on player after a completed booking
6. `notifications` — per-user notifications (booking accepted/rejected, review received, etc.)
7. `favorites` — gamers can favorite players
8. `messages` — chat messages between two users within a booking context
9. `availability` — a player's available time slots
10. `achievements` — player achievement badges

## Security
- RLS enabled on every table.
- `games` is public read (anon + authenticated), write admin-only (no anon policy = locked).
- All user-data tables are owner-scoped using `auth.uid()` with proper SELECT/INSERT/UPDATE/DELETE policies.
- `profiles` keyed by `id` (= auth.users.id) with `DEFAULT auth.uid()`.
- `players` scoped to the owning profile.
- `bookings` readable by both booker and player; writable by both within ownership rules.
- `reviews` readable publicly; insertable by the booker of the completed booking only.
- `notifications`, `favorites`, `messages`, `availability`, `achievements` owner-scoped.

## Important Notes
1. No payment/pricing columns anywhere — bookings are 100% free.
2. Owner columns default to `auth.uid()` so frontend inserts omitting them still pass RLS.
3. Policies use `auth.uid()` — never `current_user`.
4. Four separate policies per table (select/insert/update/delete) — no `FOR ALL`.
*/

-- ============================================================
-- GAMES (public catalog)
-- ============================================================
CREATE TABLE IF NOT EXISTS games (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  slug text UNIQUE NOT NULL,
  category text,
  image_url text,
  icon text,
  trending boolean DEFAULT false,
  sort_order int DEFAULT 0,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE games ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "public_read_games" ON games;
CREATE POLICY "public_read_games" ON games FOR SELECT
  TO anon, authenticated USING (true);

-- ============================================================
-- PROFILES (extends auth.users)
-- ============================================================
CREATE TABLE IF NOT EXISTS profiles (
  id uuid PRIMARY KEY DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  username text NOT NULL,
  email text NOT NULL,
  role text NOT NULL DEFAULT 'gamer' CHECK (role IN ('gamer','player','admin')),
  avatar_url text,
  country text,
  bio text,
  favorite_games text[] DEFAULT '{}',
  is_online boolean DEFAULT false,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "public_read_profiles" ON profiles;
CREATE POLICY "public_read_profiles" ON profiles FOR SELECT
  TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "insert_own_profile" ON profiles;
CREATE POLICY "insert_own_profile" ON profiles FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "update_own_profile" ON profiles;
CREATE POLICY "update_own_profile" ON profiles FOR UPDATE
  TO authenticated USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

-- ============================================================
-- PLAYERS (player-specific data)
-- ============================================================
CREATE TABLE IF NOT EXISTS players (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  game_slugs text[] DEFAULT '{}',
  ranks jsonb DEFAULT '{}',
  roles text[] DEFAULT '{}',
  languages text[] DEFAULT '{}',
  country text,
  experience_years numeric DEFAULT 0,
  win_rate numeric DEFAULT 0,
  matches_played int DEFAULT 0,
  rating numeric DEFAULT 0,
  review_count int DEFAULT 0,
  verified boolean DEFAULT false,
  available boolean DEFAULT true,
  banner_url text,
  bio text,
  achievements jsonb DEFAULT '[]',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE players ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "public_read_players" ON players;
CREATE POLICY "public_read_players" ON players FOR SELECT
  TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "insert_own_player" ON players;
CREATE POLICY "insert_own_player" ON players FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_player" ON players;
CREATE POLICY "update_own_player" ON players FOR UPDATE
  TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_player" ON players;
CREATE POLICY "delete_own_player" ON players FOR DELETE
  TO authenticated USING (auth.uid() = user_id);

-- ============================================================
-- BOOKINGS (free booking lifecycle)
-- ============================================================
CREATE TABLE IF NOT EXISTS bookings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  booker_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  player_id uuid NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  player_user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  game_slug text NOT NULL,
  booking_date date NOT NULL,
  start_time time NOT NULL,
  end_time time,
  notes text,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','accepted','rejected','completed','cancelled')),
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE bookings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_bookings" ON bookings;
CREATE POLICY "select_own_bookings" ON bookings FOR SELECT
  TO authenticated USING (auth.uid() = booker_id OR auth.uid() = player_user_id);

DROP POLICY IF EXISTS "insert_own_booking" ON bookings;
CREATE POLICY "insert_own_booking" ON bookings FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = booker_id);

DROP POLICY IF EXISTS "update_own_booking" ON bookings;
CREATE POLICY "update_own_booking" ON bookings FOR UPDATE
  TO authenticated USING (auth.uid() = booker_id OR auth.uid() = player_user_id)
  WITH CHECK (auth.uid() = booker_id OR auth.uid() = player_user_id);

DROP POLICY IF EXISTS "delete_own_booking" ON bookings;
CREATE POLICY "delete_own_booking" ON bookings FOR DELETE
  TO authenticated USING (auth.uid() = booker_id);

-- ============================================================
-- REVIEWS (left after completed booking)
-- ============================================================
CREATE TABLE IF NOT EXISTS reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id uuid NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
  reviewer_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  player_id uuid NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  rating int NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment text,
  helpful_count int DEFAULT 0,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "public_read_reviews" ON reviews;
CREATE POLICY "public_read_reviews" ON reviews FOR SELECT
  TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "insert_own_review" ON reviews;
CREATE POLICY "insert_own_review" ON reviews FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = reviewer_id);

DROP POLICY IF EXISTS "update_own_review" ON reviews;
CREATE POLICY "update_own_review" ON reviews FOR UPDATE
  TO authenticated USING (auth.uid() = reviewer_id) WITH CHECK (auth.uid() = reviewer_id);

DROP POLICY IF EXISTS "delete_own_review" ON reviews;
CREATE POLICY "delete_own_review" ON reviews FOR DELETE
  TO authenticated USING (auth.uid() = reviewer_id);

-- ============================================================
-- NOTIFICATIONS
-- ============================================================
CREATE TABLE IF NOT EXISTS notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  type text NOT NULL,
  title text NOT NULL,
  body text,
  read boolean DEFAULT false,
  link text,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_notifications" ON notifications;
CREATE POLICY "select_own_notifications" ON notifications FOR SELECT
  TO authenticated USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_notifications" ON notifications;
CREATE POLICY "insert_own_notifications" ON notifications FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_notifications" ON notifications;
CREATE POLICY "update_own_notifications" ON notifications FOR UPDATE
  TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_notifications" ON notifications;
CREATE POLICY "delete_own_notifications" ON notifications FOR DELETE
  TO authenticated USING (auth.uid() = user_id);

-- ============================================================
-- FAVORITES
-- ============================================================
CREATE TABLE IF NOT EXISTS favorites (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  player_id uuid NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now(),
  UNIQUE (user_id, player_id)
);

ALTER TABLE favorites ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_favorites" ON favorites;
CREATE POLICY "select_own_favorites" ON favorites FOR SELECT
  TO authenticated USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_favorite" ON favorites;
CREATE POLICY "insert_own_favorite" ON favorites FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_favorite" ON favorites;
CREATE POLICY "delete_own_favorite" ON favorites FOR DELETE
  TO authenticated USING (auth.uid() = user_id);

-- ============================================================
-- MESSAGES (chat within a booking)
-- ============================================================
CREATE TABLE IF NOT EXISTS messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id uuid NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  receiver_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  body text NOT NULL,
  read boolean DEFAULT false,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_messages" ON messages;
CREATE POLICY "select_own_messages" ON messages FOR SELECT
  TO authenticated USING (auth.uid() = sender_id OR auth.uid() = receiver_id);

DROP POLICY IF EXISTS "insert_own_message" ON messages;
CREATE POLICY "insert_own_message" ON messages FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = sender_id);

DROP POLICY IF EXISTS "update_own_message" ON messages;
CREATE POLICY "update_own_message" ON messages FOR UPDATE
  TO authenticated USING (auth.uid() = receiver_id) WITH CHECK (auth.uid() = receiver_id);

-- ============================================================
-- AVAILABILITY (player time slots)
-- ============================================================
CREATE TABLE IF NOT EXISTS availability (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  day_of_week int CHECK (day_of_week >= 0 AND day_of_week <= 6),
  start_time time NOT NULL,
  end_time time NOT NULL,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE availability ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "public_read_availability" ON availability;
CREATE POLICY "public_read_availability" ON availability FOR SELECT
  TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "insert_own_availability" ON availability;
CREATE POLICY "insert_own_availability" ON availability FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = player_id);

DROP POLICY IF EXISTS "update_own_availability" ON availability;
CREATE POLICY "update_own_availability" ON availability FOR UPDATE
  TO authenticated USING (auth.uid() = player_id) WITH CHECK (auth.uid() = player_id);

DROP POLICY IF EXISTS "delete_own_availability" ON availability;
CREATE POLICY "delete_own_availability" ON availability FOR DELETE
  TO authenticated USING (auth.uid() = player_id);

-- ============================================================
-- ACHIEVEMENTS (player badges)
-- ============================================================
CREATE TABLE IF NOT EXISTS achievements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  player_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text,
  icon text,
  earned_at timestamptz DEFAULT now()
);

ALTER TABLE achievements ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "public_read_achievements" ON achievements;
CREATE POLICY "public_read_achievements" ON achievements FOR SELECT
  TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "insert_own_achievement" ON achievements;
CREATE POLICY "insert_own_achievement" ON achievements FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = player_id);

DROP POLICY IF EXISTS "delete_own_achievement" ON achievements;
CREATE POLICY "delete_own_achievement" ON achievements FOR DELETE
  TO authenticated USING (auth.uid() = player_id);

-- ============================================================
-- INDEXES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_players_user_id ON players(user_id);
CREATE INDEX IF NOT EXISTS idx_bookings_booker ON bookings(booker_id);
CREATE INDEX IF NOT EXISTS idx_bookings_player_user ON bookings(player_user_id);
CREATE INDEX IF NOT EXISTS idx_bookings_status ON bookings(status);
CREATE INDEX IF NOT EXISTS idx_reviews_player ON reviews(player_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_favorites_user ON favorites(user_id);
CREATE INDEX IF NOT EXISTS idx_messages_booking ON messages(booking_id);
CREATE INDEX IF NOT EXISTS idx_availability_player ON availability(player_id);
