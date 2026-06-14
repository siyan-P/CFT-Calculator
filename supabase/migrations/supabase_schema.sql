-- Supabase Schema Migration for CFT Calculator

CREATE TABLE sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft',
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE log_entries (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id UUID REFERENCES sessions(id) ON DELETE CASCADE,
  row_number INTEGER NOT NULL,
  circumference_inches NUMERIC(10,4) NOT NULL,
  length_feet NUMERIC(10,4) NOT NULL,
  cft NUMERIC(10,4) NOT NULL,
  log_class TEXT NOT NULL,
  is_class_overridden BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE pricing (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id UUID REFERENCES sessions(id) ON DELETE CASCADE UNIQUE,
  class_a_rate NUMERIC(12,2) DEFAULT 0,
  class_b_rate NUMERIC(12,2) DEFAULT 0,
  second_class_rate NUMERIC(12,2) DEFAULT 0,
  third_class_rate NUMERIC(12,2) DEFAULT 0,
  deduction_amount NUMERIC(12,2) DEFAULT 0,
  deduction_comment TEXT,
  total_amount NUMERIC(12,2) DEFAULT 0,
  final_total NUMERIC(12,2) DEFAULT 0,
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- Row Level Security
ALTER TABLE sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE log_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE pricing ENABLE ROW LEVEL SECURITY;

-- Users see only their own data
CREATE POLICY "own sessions" ON sessions FOR ALL USING (auth.uid() = user_id);
CREATE POLICY "own entries" ON log_entries FOR ALL USING (
  session_id IN (SELECT id FROM sessions WHERE user_id = auth.uid())
);
CREATE POLICY "own pricing" ON pricing FOR ALL USING (
  session_id IN (SELECT id FROM sessions WHERE user_id = auth.uid())
);
