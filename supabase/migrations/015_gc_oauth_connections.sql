-- Per-landlord GoCardless OAuth connections.
-- Each landlord connects their OWN GoCardless account; rent collects straight
-- into their account and never touches Abode's — no client-money handling.

create table public.gc_connections (
  landlord_id uuid primary key references public.profiles(id) on delete cascade,
  access_token text not null,
  organisation_id text,
  connected_at timestamptz not null default now()
);

-- Tokens are secrets: RLS on, NO policies for authenticated users.
-- Only service_role (edge functions) touches this table.
alter table public.gc_connections enable row level security;
grant all on public.gc_connections to service_role;
revoke all on public.gc_connections from authenticated, anon;

-- Short-lived state tokens for the OAuth redirect round-trip.
create table public.gc_oauth_states (
  state text primary key,
  landlord_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.gc_oauth_states enable row level security;
grant all on public.gc_oauth_states to service_role;
revoke all on public.gc_oauth_states from authenticated, anon;

-- Lets the app show connection status without ever exposing the token.
create or replace function public.gc_connected()
returns boolean
language sql security definer set search_path = public as $$
  select exists (select 1 from gc_connections where landlord_id = auth.uid());
$$;

revoke execute on function public.gc_connected() from public, anon;
grant execute on function public.gc_connected() to authenticated;
