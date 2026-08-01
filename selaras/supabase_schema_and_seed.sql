-- ========================================================
-- SELARAS DATABASE SCHEMA & SEED DATA (SUPABASE / POSTGRESQL)
-- Versi: 1.0 (MVP)
-- ========================================================

-- 1. PROFIL PENGGUNA
CREATE TABLE IF NOT EXISTS public.users_profile (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT,
  weight_kg DECIMAL(5, 2),
  height_cm DECIMAL(5, 2),
  age INTEGER,
  gender TEXT CHECK (gender IN ('male', 'female')),
  activity_level TEXT CHECK (activity_level IN ('sedentary', 'light', 'moderate', 'active', 'very_active')),
  monthly_income DECIMAL(15, 2),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- RLS Profil Pengguna
ALTER TABLE public.users_profile ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage their own profile" ON public.users_profile
  FOR ALL USING (auth.uid() = id);

-- 2. KATEGORI TRANSAKSI KEUANGAN
CREATE TABLE IF NOT EXISTS public.transaction_categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  type TEXT CHECK (type IN ('income', 'expense', 'both')) NOT NULL,
  icon TEXT,
  color TEXT,
  is_default BOOLEAN DEFAULT true
);

-- RLS Kategori Transaksi
ALTER TABLE public.transaction_categories ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public read transaction categories" ON public.transaction_categories
  FOR SELECT USING (true);

-- 3. TRANSAKSI KEUANGAN
CREATE TABLE IF NOT EXISTS public.transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  category_id UUID REFERENCES public.transaction_categories(id),
  amount DECIMAL(15, 2) NOT NULL,
  type TEXT CHECK (type IN ('income', 'expense')) NOT NULL,
  description TEXT,
  transaction_date DATE NOT NULL DEFAULT CURRENT_DATE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- RLS Transaksi
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage their own transactions" ON public.transactions
  FOR ALL USING (auth.uid() = user_id);

-- 4. DATABASE FOOD & GIZI INDONESIA
CREATE TABLE IF NOT EXISTS public.food_database (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  category TEXT,
  calories_per_serving DECIMAL(6, 2) NOT NULL,
  protein_g DECIMAL(5, 2) NOT NULL,
  carbs_g DECIMAL(5, 2) NOT NULL,
  fat_g DECIMAL(5, 2) NOT NULL,
  serving_size TEXT,
  serving_size_desc TEXT,
  serving_weight_g DECIMAL(6, 2),
  source TEXT DEFAULT 'Tabel Komposisi Pangan Indonesia'
);

-- RLS Food Database
ALTER TABLE public.food_database ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public read food database" ON public.food_database
  FOR SELECT USING (true);

-- 5. LOG FOOD (CATATAN MAKANAN HARIAN)
CREATE TABLE IF NOT EXISTS public.food_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  food_name TEXT NOT NULL,
  calories DECIMAL(6, 2) NOT NULL,
  protein_g DECIMAL(5, 2) NOT NULL,
  carbs_g DECIMAL(5, 2) NOT NULL,
  fat_g DECIMAL(5, 2) NOT NULL,
  serving_qty DECIMAL(4, 2) DEFAULT 1.0,
  meal_type TEXT CHECK (meal_type IN ('breakfast', 'lunch', 'dinner', 'snack')) NOT NULL,
  logged_at TIMESTAMPTZ DEFAULT NOW()
);

-- RLS Food Logs
ALTER TABLE public.food_logs ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage their own food logs" ON public.food_logs
  FOR ALL USING (auth.uid() = user_id);

-- 6. LOG AIR MINUM
CREATE TABLE IF NOT EXISTS public.water_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  amount_ml INTEGER NOT NULL,
  logged_at TIMESTAMPTZ DEFAULT NOW()
);

-- RLS Water Logs
ALTER TABLE public.water_logs ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage their own water logs" ON public.water_logs
  FOR ALL USING (auth.uid() = user_id);

-- 7. LOG BERAT BADAN
CREATE TABLE IF NOT EXISTS public.weight_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    weight_kg NUMERIC NOT NULL,
    logged_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.weight_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage their own weight logs"
    ON public.weight_logs
    FOR ALL
    USING (auth.uid() = user_id);

-- 8. SAVINGS GOALS TABLE (Fase 2)
CREATE TABLE IF NOT EXISTS public.savings_goals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    target_amount NUMERIC NOT NULL,
    current_amount NUMERIC DEFAULT 0,
    target_date TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.savings_goals ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage their own savings goals"
    ON public.savings_goals
    FOR ALL
    USING (auth.uid() = user_id);

-- 9. BUDGETS TABLE (Fase 2)
CREATE TABLE IF NOT EXISTS public.budgets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    category TEXT NOT NULL,
    monthly_limit NUMERIC NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE (user_id, category)
);

ALTER TABLE public.budgets ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage their own category budgets"
    ON public.budgets
    FOR ALL
    USING (auth.uid() = user_id);

-- 10. SUPPLEMENTS & VITAMINS TABLE (Fase 2)
CREATE TABLE IF NOT EXISTS public.supplements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    dosage TEXT NOT NULL,
    schedule_time TEXT NOT NULL,
    is_taken_today BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.supplements ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage their own supplements"
    ON public.supplements
    FOR ALL
    USING (auth.uid() = user_id);

-- 11. BILL REMINDERS TABLE (Fase 2)
CREATE TABLE IF NOT EXISTS public.bill_reminders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    amount NUMERIC NOT NULL,
    due_date TIMESTAMP WITH TIME ZONE NOT NULL,
    is_paid BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.bill_reminders ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage their own bill reminders"
    ON public.bill_reminders
    FOR ALL
    USING (auth.uid() = user_id);

-- 12. RECEIPTS SCAN LOG TABLE (Fase 2)
CREATE TABLE IF NOT EXISTS public.receipts_scan_log (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    merchant_name TEXT,
    total_amount NUMERIC,
    raw_ocr_text TEXT,
    items JSONB,
    scanned_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.receipts_scan_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage their own receipt scan logs"
    ON public.receipts_scan_log
    FOR ALL
    USING (auth.uid() = user_id);

-- ========================================================
-- SEED DATA: KATEGORI TRANSAKSI DEFAULT
-- ========================================================
INSERT INTO public.transaction_categories (name, type, icon, color) VALUES
  ('Makanan & Minuman', 'expense', 'restaurant', '#9C6A1F'),
  ('Transportasi', 'expense', 'directions_car', '#3C5C77'),
  ('Belanja Harian', 'expense', 'shopping_bag', '#1C4E45'),
  ('Hiburan & Rekreasi', 'expense', 'sports_esports', '#8C3A28'),
  ('Tagihan & Utilitas', 'expense', 'receipt', '#5A8AAE'),
  ('Kesehatan & Obat', 'expense', 'medical_services', '#8C3A28'),
  ('Pendidikan', 'expense', 'school', '#1C4E45'),
  ('Gaji Bulanan', 'income', 'payments', '#1C4E45'),
  ('Bonus & Insentif', 'income', 'card_giftcard', '#9C6A1F'),
  ('Lain-lain', 'both', 'more_horiz', '#6B6D63')
ON CONFLICT DO NOTHING;

-- ========================================================
-- SEED DATA: FOOD DATABASE MAKANAN INDONESIA (50+ ITEMS)
-- Berdasarkan Tabel Komposisi Pangan Indonesia (TKPI)
-- ========================================================
INSERT INTO public.food_database (name, calories_per_serving, protein_g, carbs_g, fat_g, serving_size) VALUES
  ('Nasi Putih', 204.0, 4.2, 44.1, 0.4, '1 piring (150g)'),
  ('Nasi Goreng', 330.0, 8.5, 45.0, 12.0, '1 piring (200g)'),
  ('Nasi Uduk', 260.0, 5.0, 40.0, 9.0, '1 piring (150g)'),
  ('Nasi Kuning', 250.0, 4.8, 38.5, 8.5, '1 piring (150g)'),
  ('Ayam Goreng Dada', 260.0, 30.0, 0.0, 15.0, '1 potong (100g)'),
  ('Ayam Goreng Paha', 280.0, 24.0, 0.0, 20.0, '1 potong (100g)'),
  ('Ayam Bakar', 220.0, 28.0, 3.0, 10.0, '1 potong (100g)'),
  ('Telur Dada Goreng', 154.0, 12.6, 1.1, 10.6, '1 butir'),
  ('Telur Rebus', 78.0, 6.3, 0.6, 5.3, '1 butir'),
  ('Telur Ceplok', 110.0, 6.3, 0.6, 9.0, '1 butir'),
  ('Tahu Goreng', 75.0, 5.0, 2.0, 5.5, '1 potong'),
  ('Tahu Bacem', 85.0, 5.5, 8.0, 3.0, '1 potong'),
  ('Tempe Goreng', 120.0, 7.0, 6.0, 8.0, '1 potong'),
  ('Tempe Bacem', 130.0, 7.5, 12.0, 4.0, '1 potong'),
  ('Rendang Daging Sapi', 290.0, 24.0, 8.0, 18.0, '1 potong (100g)'),
  ('Empal Daging', 240.0, 22.0, 6.0, 14.0, '1 potong (80g)'),
  ('Soto Ayam', 280.0, 22.0, 18.0, 12.0, '1 mangkok'),
  ('Soto Daging Sapi', 350.0, 25.0, 15.0, 22.0, '1 mangkok'),
  ('Bakso Sapi Kuah', 320.0, 18.0, 25.0, 16.0, '1 mangkok (5 bakso)'),
  ('Mie Ayam', 410.0, 16.0, 58.0, 14.0, '1 mangkok'),
  ('Mie Instan Goreng', 380.0, 8.0, 54.0, 14.0, '1 bungkus'),
  ('Mie Instan Kuah', 330.0, 7.0, 48.0, 12.0, '1 bungkus'),
  ('Gado-Gado', 230.0, 10.0, 28.0, 9.0, '1 porsi + bumbu kacang'),
  ('Ketoprak', 340.0, 12.0, 45.0, 13.0, '1 porsi'),
  ('Pecel Lele', 310.0, 22.0, 8.0, 21.0, '1 ekor lele + sambal'),
  ('Sate Ayam (5 tusuk)', 240.0, 20.0, 12.0, 13.0, '5 tusuk + bumbu'),
  ('Sate Kambing (5 tusuk)', 310.0, 23.0, 6.0, 21.0, '5 tusuk'),
  ('Capcay Goreng', 160.0, 6.0, 18.0, 7.0, '1 piring'),
  ('Sayur Asem', 80.0, 2.5, 14.0, 1.5, '1 mangkok'),
  ('Sayur Lodeh', 140.0, 4.0, 12.0, 9.0, '1 mangkok'),
  ('Pisang Goreng', 140.0, 1.5, 24.0, 5.0, '1 buah'),
  ('Bakwan / Bala-bala', 150.0, 2.5, 18.0, 8.0, '1 buah'),
  ('Mendoan', 140.0, 4.5, 12.0, 9.0, '1 lembar'),
  ('Roti Tawar (2 lembar)', 160.0, 5.0, 30.0, 2.0, '2 lembar'),
  ('Kopi Susu Gula Aren', 180.0, 3.5, 26.0, 7.0, '1 cangkir (250ml)'),
  ('Teh Manis Hangat', 90.0, 0.0, 22.0, 0.0, '1 gelas (200ml)'),
  ('Es Jeruk Peras', 110.0, 0.8, 26.0, 0.2, '1 gelas'),
  ('Jus Alpukat + Kental Manis', 290.0, 3.0, 35.0, 16.0, '1 gelas (300ml)'),
  ('Air Mineral', 0.0, 0.0, 0.0, 0.0, '1 gelas (250ml)')
ON CONFLICT DO NOTHING;
