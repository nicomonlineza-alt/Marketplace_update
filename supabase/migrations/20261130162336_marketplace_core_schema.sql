CREATE TABLE IF NOT EXISTS public.organizations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text NOT NULL, slug text NOT NULL UNIQUE,
  business_type text, website text, country text NOT NULL DEFAULT 'South Africa',
  timezone text NOT NULL DEFAULT 'Africa/Johannesburg', currency text NOT NULL DEFAULT 'ZAR',
  is_active boolean NOT NULL DEFAULT true, created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.organization_members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role text NOT NULL DEFAULT 'staff' CHECK (role IN ('owner','admin','manager','staff','viewer')),
  created_at timestamptz NOT NULL DEFAULT now(), UNIQUE (organization_id, user_id)
);
CREATE TABLE IF NOT EXISTS public.products (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  sku text, name text NOT NULL, category text, description text, specifications jsonb NOT NULL DEFAULT '{}'::jsonb,
  cost_price numeric(12,2), selling_price numeric(12,2), currency text NOT NULL DEFAULT 'ZAR',
  cost_price_vat_inclusive boolean NOT NULL DEFAULT false, selling_price_vat_inclusive boolean NOT NULL DEFAULT true,
  stock_status text NOT NULL DEFAULT 'unknown' CHECK (stock_status IN ('in_stock','low_stock','out_of_stock','made_to_order','unknown')),
  stock_quantity integer, is_active boolean NOT NULL DEFAULT true, source_reference text,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (organization_id, sku), CHECK (cost_price IS NULL OR cost_price >= 0),
  CHECK (selling_price IS NULL OR selling_price >= 0), CHECK (stock_quantity IS NULL OR stock_quantity >= 0)
);
CREATE TABLE IF NOT EXISTS public.product_knowledge (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  product_id uuid REFERENCES public.products(id) ON DELETE CASCADE, title text NOT NULL, content text NOT NULL,
  knowledge_type text NOT NULL DEFAULT 'faq' CHECK (knowledge_type IN ('faq','specification','warranty','delivery','care','policy','general')),
  source_name text, source_url text, verified boolean NOT NULL DEFAULT false, verified_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.sales_contacts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  first_name text, last_name text, email text, phone text, company_name text,
  source_channel text CHECK (source_channel IS NULL OR source_channel IN ('marketplace','messenger','telegram','gmail','website','manual','other')),
  lifecycle_stage text NOT NULL DEFAULT 'new' CHECK (lifecycle_stage IN ('new','engaged','qualified','customer','lost')),
  consent_status text NOT NULL DEFAULT 'unknown' CHECK (consent_status IN ('unknown','given','withdrawn')),
  hubspot_contact_id text, notes text, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.conversations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  contact_id uuid REFERENCES public.sales_contacts(id) ON DELETE SET NULL,
  channel text NOT NULL CHECK (channel IN ('messenger','telegram','gmail','website','marketplace','other')),
  external_thread_id text, subject text,
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','waiting','resolved','closed','needs_human')),
  assigned_to uuid REFERENCES auth.users(id) ON DELETE SET NULL, ai_enabled boolean NOT NULL DEFAULT true,
  last_message_at timestamptz, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.conversation_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  conversation_id uuid NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  external_message_id text, direction text NOT NULL CHECK (direction IN ('inbound','outbound','internal')),
  sender_type text NOT NULL CHECK (sender_type IN ('customer','ai','staff','system')), body text NOT NULL,
  attachments jsonb NOT NULL DEFAULT '[]'::jsonb,
  delivery_status text NOT NULL DEFAULT 'received' CHECK (delivery_status IN ('received','queued','sent','delivered','failed','read')),
  ai_model text, created_at timestamptz NOT NULL DEFAULT now(), UNIQUE (organization_id, external_message_id)
);
CREATE TABLE IF NOT EXISTS public.listing_drafts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  product_id uuid REFERENCES public.products(id) ON DELETE SET NULL,
  channel text NOT NULL DEFAULT 'facebook_marketplace' CHECK (channel IN ('facebook_marketplace','other')),
  title text NOT NULL, description text, price numeric(12,2), currency text NOT NULL DEFAULT 'ZAR',
  condition text, location text, image_urls jsonb NOT NULL DEFAULT '[]'::jsonb,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','pending_approval','approved','published_manual','published_api','needs_update','archived')),
  external_listing_url text, approved_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  approved_at timestamptz, published_at timestamptz, created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(), CHECK (price IS NULL OR price >= 0)
);
CREATE TABLE IF NOT EXISTS public.channel_connections (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  provider text NOT NULL CHECK (provider IN ('hubspot','telegram','gmail','meta_messenger','facebook_marketplace','website')),
  display_name text, external_account_id text,
  connection_status text NOT NULL DEFAULT 'not_connected' CHECK (connection_status IN ('not_connected','pending','connected','expired','error')),
  secret_reference text, scopes text[] NOT NULL DEFAULT '{}', last_checked_at timestamptz, last_error text,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (organization_id, provider, external_account_id)
);
CREATE TABLE IF NOT EXISTS public.sales_activity (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  contact_id uuid REFERENCES public.sales_contacts(id) ON DELETE SET NULL,
  conversation_id uuid REFERENCES public.conversations(id) ON DELETE SET NULL,
  activity_type text NOT NULL CHECK (activity_type IN ('lead_created','message_received','message_sent','follow_up_due','follow_up_sent','meeting_booked','deal_qualified','human_takeover','listing_created','listing_published','crm_synced','other')),
  summary text NOT NULL, metadata jsonb NOT NULL DEFAULT '{}'::jsonb, created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.leads ADD COLUMN IF NOT EXISTS organization_id uuid REFERENCES public.organizations(id) ON DELETE CASCADE;
CREATE INDEX IF NOT EXISTS idx_products_org_active ON public.products (organization_id, is_active);
CREATE INDEX IF NOT EXISTS idx_product_knowledge_org_product ON public.product_knowledge (organization_id, product_id);
CREATE INDEX IF NOT EXISTS idx_contacts_org_email ON public.sales_contacts (organization_id, email);
CREATE INDEX IF NOT EXISTS idx_contacts_org_phone ON public.sales_contacts (organization_id, phone);
CREATE INDEX IF NOT EXISTS idx_conversations_org_status ON public.conversations (organization_id, status, last_message_at DESC);
CREATE INDEX IF NOT EXISTS idx_messages_conversation_created ON public.conversation_messages (conversation_id, created_at);
CREATE INDEX IF NOT EXISTS idx_listing_drafts_org_status ON public.listing_drafts (organization_id, status, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_sales_activity_org_created ON public.sales_activity (organization_id, created_at DESC);
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['organizations','organization_members','products','product_knowledge','sales_contacts','conversations','conversation_messages','listing_drafts','channel_connections','sales_activity','leads']
  LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON TABLE public.%I FROM anon, authenticated', t);
    EXECUTE format('GRANT ALL ON TABLE public.%I TO service_role', t);
  END LOOP;
END $$;
