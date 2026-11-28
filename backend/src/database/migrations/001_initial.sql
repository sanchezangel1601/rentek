CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TYPE machine_status AS ENUM ('available', 'on_site', 'maintenance', 'inactive');

CREATE TABLE companies (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  tax_id text UNIQUE,
  billing_address text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE customers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid REFERENCES companies(id) ON DELETE SET NULL,
  name text NOT NULL,
  email text NOT NULL UNIQUE,
  phone text,
  tax_id text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE machines (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL UNIQUE,
  brand text NOT NULL,
  model text NOT NULL,
  name text NOT NULL,
  category text NOT NULL,
  description text NOT NULL,
  status machine_status NOT NULL DEFAULT 'available',
  specifications jsonb NOT NULL DEFAULT '{}'::jsonb,
  depot_lat double precision,
  depot_lng double precision,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE machine_rates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  machine_id uuid NOT NULL REFERENCES machines(id) ON DELETE CASCADE,
  period text NOT NULL CHECK (period IN ('day', 'week', 'month')),
  amount numeric(12, 2) NOT NULL CHECK (amount >= 0),
  currency char(3) NOT NULL DEFAULT 'MXN',
  UNIQUE (machine_id, period)
);

CREATE TABLE maintenance_windows (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  machine_id uuid NOT NULL REFERENCES machines(id) ON DELETE CASCADE,
  during daterange NOT NULL,
  notes text,
  CHECK (NOT isempty(during))
);

CREATE TABLE quotes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  machine_id uuid NOT NULL REFERENCES machines(id),
  customer_id uuid REFERENCES customers(id) ON DELETE SET NULL,
  start_date date NOT NULL,
  end_date date NOT NULL,
  rental_days integer NOT NULL CHECK (rental_days > 0),
  destination_address text NOT NULL,
  destination_lat double precision NOT NULL,
  destination_lng double precision NOT NULL,
  with_operator boolean NOT NULL DEFAULT false,
  rent_amount numeric(12, 2) NOT NULL CHECK (rent_amount >= 0),
  freight_amount numeric(12, 2) NOT NULL CHECK (freight_amount >= 0),
  operator_amount numeric(12, 2) NOT NULL DEFAULT 0 CHECK (operator_amount >= 0),
  total_amount numeric(12, 2) NOT NULL CHECK (total_amount >= 0),
  route_distance_meters integer,
  route_duration_seconds integer,
  route_source text NOT NULL,
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'accepted', 'expired', 'cancelled')),
  expires_at timestamptz NOT NULL DEFAULT now() + interval '72 hours',
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (end_date > start_date)
);

CREATE TABLE rentals (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  quote_id uuid NOT NULL UNIQUE REFERENCES quotes(id),
  machine_id uuid NOT NULL REFERENCES machines(id),
  customer_id uuid REFERENCES customers(id) ON DELETE SET NULL,
  start_date date NOT NULL,
  end_date date NOT NULL,
  status text NOT NULL DEFAULT 'reserved'
    CHECK (status IN ('reserved', 'confirmed', 'active', 'completed', 'cancelled')),
  destination_address text NOT NULL,
  total_amount numeric(12, 2) NOT NULL CHECK (total_amount >= 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (end_date > start_date),
  EXCLUDE USING gist (
    machine_id WITH =,
    daterange(start_date, end_date, '[)') WITH &&
  ) WHERE (status IN ('reserved', 'confirmed', 'active'))
);

CREATE TABLE deliveries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  rental_id uuid NOT NULL REFERENCES rentals(id) ON DELETE CASCADE,
  direction text NOT NULL CHECK (direction IN ('delivery', 'pickup')),
  scheduled_at timestamptz,
  address text NOT NULL,
  distance_meters integer,
  duration_seconds integer,
  freight_amount numeric(12, 2) NOT NULL CHECK (freight_amount >= 0),
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'scheduled', 'in_transit', 'completed', 'cancelled')),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE knowledge_chunks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  source text NOT NULL,
  title text NOT NULL,
  content text NOT NULL,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  embedding vector(1536),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE schema_migrations (
  name text PRIMARY KEY,
  applied_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX machines_category_status_idx ON machines(category, status);
CREATE INDEX rentals_machine_dates_idx ON rentals USING gist (
  machine_id, daterange(start_date, end_date, '[)')
);
CREATE INDEX maintenance_machine_dates_idx ON maintenance_windows USING gist (
  machine_id, during
);
CREATE INDEX quotes_customer_created_idx ON quotes(customer_id, created_at DESC);
CREATE INDEX knowledge_chunks_embedding_idx ON knowledge_chunks
  USING hnsw (embedding vector_cosine_ops) WHERE embedding IS NOT NULL;
