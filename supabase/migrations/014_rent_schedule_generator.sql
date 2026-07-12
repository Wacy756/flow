-- Rent payment schedule generator.
-- Auto-creates monthly rent_payments rows when a tenancy becomes active and
-- keeps the schedule topped up, so gocardless-auto-collect always has a due
-- row to collect against. Previously rows only existed if the landlord logged
-- them by hand.

-- One row per tenancy per due date (also makes generation idempotent).
create unique index if not exists rent_payments_tenancy_due_date_key
  on public.rent_payments (tenancy_id, due_date);

-- Generate rent rows for one tenancy from its anchor date (start_date, else
-- move_in_date, else created_at) through p_horizon_days from today.
-- Month arithmetic is computed from the anchor each time (anchor + n months),
-- so a tenancy starting on the 31st clamps correctly in short months without
-- drifting.
create or replace function public.generate_rent_payments(
  p_tenancy_id uuid,
  p_horizon_days int default 35
) returns int
language plpgsql security definer set search_path = public as $$
declare
  v_tenancy record;
  v_anchor date;
  v_rent numeric;
  v_n int;
  v_due date;
  v_inserted int := 0;
begin
  select id, landlord_id, status, monthly_rent, start_date, move_in_date, created_at, end_date
    into v_tenancy
  from tenancies where id = p_tenancy_id;

  if v_tenancy.id is null or v_tenancy.status <> 'active' then return 0; end if;

  v_rent := coalesce(v_tenancy.monthly_rent, 0);
  if v_rent <= 0 then return 0; end if;

  v_anchor := coalesce(v_tenancy.start_date, v_tenancy.move_in_date, v_tenancy.created_at::date);
  if v_anchor is null then return 0; end if;

  -- First due date not in the past month window: start at the anchor itself if
  -- it's today or later, otherwise at the first occurrence >= today.
  v_n := greatest(0, (extract(year from age(current_date, v_anchor)) * 12
                    + extract(month from age(current_date, v_anchor)))::int);

  loop
    v_due := (v_anchor + make_interval(months => v_n))::date;
    exit when v_due > current_date + p_horizon_days;
    if v_due >= current_date
       and (v_tenancy.end_date is null or v_due <= v_tenancy.end_date) then
      insert into rent_payments (tenancy_id, landlord_id, amount_due, due_date, status)
      values (p_tenancy_id, v_tenancy.landlord_id, v_rent, v_due, 'due')
      on conflict (tenancy_id, due_date) do nothing;
      if found then v_inserted := v_inserted + 1; end if;
    end if;
    v_n := v_n + 1;
  end loop;

  return v_inserted;
end $$;

revoke execute on function public.generate_rent_payments(uuid, int) from public;
grant execute on function public.generate_rent_payments(uuid, int) to service_role;

-- Fire when a tenancy becomes active (accept-invitation sets status='active')
-- or is created already-active.
create or replace function public.on_tenancy_activated()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'active'
     and (tg_op = 'INSERT' or old.status is distinct from 'active') then
    perform public.generate_rent_payments(new.id);
  end if;
  return new;
end $$;

revoke execute on function public.on_tenancy_activated() from public;

drop trigger if exists trg_tenancy_activated on public.tenancies;
create trigger trg_tenancy_activated
  after insert or update of status on public.tenancies
  for each row execute function public.on_tenancy_activated();

-- Daily top-up for all active tenancies, callable by pg_cron:
--   select cron.schedule('rent-schedule-topup', '10 2 * * *',
--                        $cron$select public.generate_all_rent_payments()$cron$);
create or replace function public.generate_all_rent_payments()
returns int language plpgsql security definer set search_path = public as $$
declare
  v_total int := 0;
  v_row record;
begin
  for v_row in select id from tenancies where status = 'active' loop
    v_total := v_total + public.generate_rent_payments(v_row.id);
  end loop;
  return v_total;
end $$;

revoke execute on function public.generate_all_rent_payments() from public;
grant execute on function public.generate_all_rent_payments() to service_role;
