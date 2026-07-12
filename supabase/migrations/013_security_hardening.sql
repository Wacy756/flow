-- Security hardening:
--  1. Move bank details off profiles into an owner-scoped bank_details table.
--     profiles_select_contractors exposed every contractor's plaintext sort
--     code / account number to all authenticated users; incident/application
--     counterparty policies leaked landlord details beyond their own tenants.
--  2. Tenants can no longer mark their own rent as paid (rp_tenant_update had
--     WITH CHECK (status = 'paid')) — they may only edit the notes field,
--     which is how the discrepancy flag works.
--  3. Privileged profile columns (role, selected_plan, subscription_status)
--     can no longer be self-written; plan/subscription changes come from the
--     Stripe webhook (service role) and role is fixed at signup.

-- ── 1. bank_details ─────────────────────────────────────────────────────────

create table public.bank_details (
  profile_id uuid primary key references public.profiles(id) on delete cascade,
  account_name text,
  sort_code text,
  account_number text,
  updated_at timestamptz not null default now()
);

alter table public.bank_details enable row level security;

create policy bd_owner_all on public.bank_details
  for all using (auth.uid() = profile_id) with check (auth.uid() = profile_id);

-- Tenants (including pending invitees) see their landlord's details so they
-- can pay the holding deposit / rent by transfer.
create policy bd_tenant_reads_landlord on public.bank_details
  for select using (exists (
    select 1 from public.tenancies t
    where t.landlord_id = bank_details.profile_id
      and (t.tenant_id = auth.uid()
           or (t.invited_email = auth.email() and t.status = 'pending'))
  ));

create policy bd_admin_select on public.bank_details
  for select using (exists (
    select 1 from public.profiles p where p.id = auth.uid() and p.is_admin
  ));

grant select, insert, update, delete on public.bank_details to authenticated;
grant all on public.bank_details to service_role;

insert into public.bank_details (profile_id, account_name, sort_code, account_number)
select id, bank_account_name, bank_sort_code, bank_account_number
from public.profiles
where coalesce(bank_account_name, bank_sort_code, bank_account_number) is not null;

alter table public.profiles
  drop column if exists bank_account_name,
  drop column if exists bank_sort_code,
  drop column if exists bank_account_number;

-- ── 2. rent_payments: tenant may only edit notes ────────────────────────────

drop policy if exists rp_tenant_update on public.rent_payments;

create policy rp_tenant_update on public.rent_payments
  for update
  using (exists (
    select 1 from public.tenancies t
    where t.id = rent_payments.tenancy_id and t.tenant_id = auth.uid()
  ))
  with check (exists (
    select 1 from public.tenancies t
    where t.id = rent_payments.tenancy_id and t.tenant_id = auth.uid()
  ));

create or replace function public.restrict_tenant_rent_payment_update()
returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_landlord uuid;
  v_is_admin boolean;
begin
  -- service role / server-side: auth.uid() is null
  if auth.uid() is null then return new; end if;

  select landlord_id into v_landlord from tenancies where id = new.tenancy_id;
  if auth.uid() = v_landlord then return new; end if;

  select is_admin into v_is_admin from profiles where id = auth.uid();
  if coalesce(v_is_admin, false) then return new; end if;

  if (to_jsonb(new) - 'notes') is distinct from (to_jsonb(old) - 'notes') then
    raise exception 'Tenants may only update the notes field on rent payments';
  end if;
  return new;
end $$;

revoke execute on function public.restrict_tenant_rent_payment_update() from public;

drop trigger if exists trg_restrict_tenant_rent_payment_update on public.rent_payments;
create trigger trg_restrict_tenant_rent_payment_update
  before update on public.rent_payments
  for each row execute function public.restrict_tenant_rent_payment_update();

-- ── 3. profiles: privileged columns are server-set only ─────────────────────

create or replace function public.prevent_privileged_profile_update()
returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_is_admin boolean;
begin
  if auth.uid() is null then return new; end if;

  if new.role is distinct from old.role
     or new.subscription_status is distinct from old.subscription_status
     -- selected_plan may be set once (onboarding); later changes are webhook-only
     or (new.selected_plan is distinct from old.selected_plan
         and old.selected_plan is not null) then
    select is_admin into v_is_admin from profiles where id = auth.uid();
    if not coalesce(v_is_admin, false) then
      raise exception 'This profile field can only be changed server-side';
    end if;
  end if;
  return new;
end $$;

revoke execute on function public.prevent_privileged_profile_update() from public;

drop trigger if exists trg_prevent_privileged_profile_update on public.profiles;
create trigger trg_prevent_privileged_profile_update
  before update on public.profiles
  for each row execute function public.prevent_privileged_profile_update();
