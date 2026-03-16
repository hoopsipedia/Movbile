-- The Audit Trail - Initial Database Schema
-- Supabase/PostgreSQL schema for Users, Projects, and ChangeOrders

-- Enable UUID generation
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================
-- USERS
-- ============================================================
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    company_name TEXT,
    phone TEXT,
    role TEXT NOT NULL DEFAULT 'contractor' CHECK (role IN ('contractor', 'homeowner', 'admin')),
    avatar_url TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
-- PROJECTS
-- ============================================================
CREATE TABLE projects (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    contractor_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    homeowner_id UUID REFERENCES users(id) ON DELETE SET NULL,
    title TEXT NOT NULL,
    address TEXT,
    description TEXT,
    status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'completed', 'archived')),
    base_quote_pdf_url TEXT,
    base_quote_text TEXT,          -- Extracted text from the PDF for LLM comparison
    total_original_amount NUMERIC(12,2),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
-- VOICE TRANSCRIPTS
-- ============================================================
CREATE TABLE voice_transcripts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    recorded_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    audio_url TEXT,
    transcript_text TEXT NOT NULL,
    duration_seconds INTEGER,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    synced_at TIMESTAMPTZ,         -- NULL means not yet synced from device
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
-- CHANGE ORDERS
-- ============================================================
CREATE TABLE change_orders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    transcript_id UUID REFERENCES voice_transcripts(id) ON DELETE SET NULL,
    created_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    summary TEXT NOT NULL,          -- LLM-generated summary of new work
    new_tasks JSONB NOT NULL DEFAULT '[]',  -- Array of {description, estimated_cost}
    total_additional_amount NUMERIC(12,2) NOT NULL DEFAULT 0,
    status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'pending_signature', 'signed', 'rejected')),
    signature_url TEXT,             -- Tap-to-sign link
    signed_at TIMESTAMPTZ,
    signed_by UUID REFERENCES users(id),
    pdf_url TEXT,                   -- Generated change order PDF
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
-- INDEXES
-- ============================================================
CREATE INDEX idx_projects_contractor ON projects(contractor_id);
CREATE INDEX idx_projects_homeowner ON projects(homeowner_id);
CREATE INDEX idx_transcripts_project ON voice_transcripts(project_id);
CREATE INDEX idx_change_orders_project ON change_orders(project_id);
CREATE INDEX idx_change_orders_status ON change_orders(status);

-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE voice_transcripts ENABLE ROW LEVEL SECURITY;
ALTER TABLE change_orders ENABLE ROW LEVEL SECURITY;

-- Users can read/update their own profile
CREATE POLICY users_self ON users
    FOR ALL USING (auth.uid() = id);

-- Contractors see their own projects; homeowners see projects they're on
CREATE POLICY projects_access ON projects
    FOR ALL USING (
        auth.uid() = contractor_id OR auth.uid() = homeowner_id
    );

-- Transcripts visible to project participants
CREATE POLICY transcripts_access ON voice_transcripts
    FOR ALL USING (
        project_id IN (
            SELECT id FROM projects
            WHERE contractor_id = auth.uid() OR homeowner_id = auth.uid()
        )
    );

-- Change orders visible to project participants
CREATE POLICY change_orders_access ON change_orders
    FOR ALL USING (
        project_id IN (
            SELECT id FROM projects
            WHERE contractor_id = auth.uid() OR homeowner_id = auth.uid()
        )
    );

-- ============================================================
-- UPDATED_AT TRIGGER
-- ============================================================
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER projects_updated_at BEFORE UPDATE ON projects
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER change_orders_updated_at BEFORE UPDATE ON change_orders
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();
