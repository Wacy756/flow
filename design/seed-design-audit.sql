-- ============================================================================
-- Design-audit seed data — owned entirely by the test account
--   bradsdolbs+abode-design-audit2@gmail.com
-- Idempotent: wipes and re-creates this account's data on each run.
-- Tear down: run the DELETE block alone.
-- ============================================================================

-- ── Teardown (scoped to the test landlord) ──────────────────────────────────
with me as (select id from auth.users where email = 'bradsdolbs+abode-design-audit2@gmail.com')
delete from public.rent_payments where landlord_id in (select id from me);

with me as (select id from auth.users where email = 'bradsdolbs+abode-design-audit2@gmail.com')
delete from public.incidents where tenancy_id in (select id from public.tenancies where landlord_id in (select id from me));

with me as (select id from auth.users where email = 'bradsdolbs+abode-design-audit2@gmail.com')
delete from public.compliance_certificates where property_id in (select id from public.properties where landlord_id in (select id from me));

with me as (select id from auth.users where email = 'bradsdolbs+abode-design-audit2@gmail.com')
delete from public.tenancies where landlord_id in (select id from me);

with me as (select id from auth.users where email = 'bradsdolbs+abode-design-audit2@gmail.com')
delete from public.properties where landlord_id in (select id from me);

-- ── Properties (12 — density test) ──────────────────────────────────────────
with me as (select id from auth.users where email = 'bradsdolbs+abode-design-audit2@gmail.com')
insert into public.properties (landlord_id, address_line_1, town, postcode, property_type, num_bedrooms, num_bathrooms, furnishing, epc_rating)
select me.id, v.a1, v.town, v.pc, v.pt, v.beds, v.baths, v.f, v.epc
from me, (values
  ('14 Mossley Road','Manchester','M14 5PL','house',3,1,'furnished','C'),
  ('Flat 2B, Carter House','Bristol','BS1 4DJ','flat',2,1,'part_furnished','B'),
  ('8 Carter Street','Bristol','BS3 1AA','house',4,2,'unfurnished','D'),
  ('22 Oak Avenue','Leeds','LS6 2QT','house',2,1,'furnished','C'),
  ('Flat 5, Weaver Court','Manchester','M4 1HN','flat',1,1,'furnished','B'),
  ('31 Hartley Grove','Leeds','LS7 3PD','house',3,2,'unfurnished','E'),
  ('Flat 12, The Maltings','York','YO1 7DP','flat',2,1,'part_furnished','C'),
  ('9 Fenwick Close','Sheffield','S11 8UJ','house',3,1,'furnished','D'),
  ('4 Steward Street','London','E1 6FQ','flat',2,1,'furnished','B'),
  ('118 Alderson Road','Liverpool','L15 1HG','house',2,1,'unfurnished','C'),
  ('Flat 3, Regent Quay','Newcastle','NE1 3DE','flat',1,1,'furnished','B'),
  ('27 Birchfield Lane','Nottingham','NG5 2LP','house',4,2,'part_furnished','D')
) as v(a1,town,pc,pt,beds,baths,f,epc);

-- ── Tenancies (8 active; 4 properties left vacant) ──────────────────────────
with me as (select id from auth.users where email = 'bradsdolbs+abode-design-audit2@gmail.com'),
p as (select id, address_line_1, town, postcode, property_type, num_bedrooms, num_bathrooms, furnishing,
             row_number() over (order by created_at, address_line_1) rn
      from public.properties where landlord_id in (select id from me))
insert into public.tenancies (landlord_id, property_id, status, address_line_1, town, postcode,
  property_type, num_bedrooms, num_bathrooms, furnishing, monthly_rent, deposit_amount,
  start_date, move_in_date, invited_email, deposit_scheme, next_rent_review_date)
select (select id from me), p.id, 'active', p.address_line_1, p.town, p.postcode,
  p.property_type, p.num_bedrooms, p.num_bathrooms, p.furnishing, v.rent, v.rent,
  v.sd, v.sd, v.mail, v.scheme, v.review
from p join (values
  (1, 1250.00, date '2024-05-01', 'tenant-mossley@example.com',  'dps', current_date + 21),
  (2,  975.00, date '2023-11-01', 'tenant-carterhs@example.com', 'tds', null),
  (3, 1650.00, date '2024-01-15', 'tenant-carterst@example.com', 'dps', null),
  (4,  895.00, date '2025-03-01', 'tenant-oak@example.com',      'tds', null),
  (5,  750.00, date '2024-09-01', 'tenant-weaver@example.com',   'dps', null),
  (6, 1100.00, date '2023-06-01', 'tenant-hartley@example.com',  'dps', current_date + 45),
  (7,  925.00, date '2025-01-01', 'tenant-maltings@example.com', 'tds', null),
  (8, 1195.00, date '2024-07-01', 'tenant-fenwick@example.com',  'dps', null)
) as v(rn, rent, sd, mail, scheme, review) on v.rn = p.rn;

-- ── Rent history (~200 rows; tenancy 6 is the arrears case) ─────────────────
with me as (select id from auth.users where email = 'bradsdolbs+abode-design-audit2@gmail.com'),
t as (select id, landlord_id, monthly_rent, start_date,
             row_number() over (order by created_at, address_line_1) rn
      from public.tenancies where landlord_id in (select id from me)),
months as (
  select t.id tenancy_id, t.landlord_id, t.monthly_rent, t.rn,
         (date_trunc('month', t.start_date) + (interval '1 month' * gs))::date due
  from t, generate_series(0, 30) gs
  where (date_trunc('month', t.start_date) + (interval '1 month' * gs))::date <= current_date + 14
)
insert into public.rent_payments (tenancy_id, landlord_id, amount, amount_due, amount_paid, due_date, status, paid_at, paid_date)
select tenancy_id, landlord_id, monthly_rent, monthly_rent,
  case
    when rn = 6 and due > current_date - interval '190 days' then 0            -- arrears: ~6 months unpaid
    when due > current_date then 0                                             -- upcoming
    else monthly_rent
  end,
  due,
  case
    when rn = 6 and due > current_date - interval '190 days' and due <= current_date then 'missed'
    when due > current_date then 'pending'
    when rn = 3 and extract(month from due)::int % 4 = 0 then 'late'           -- occasional late payer
    else 'paid'
  end,
  case when due <= current_date and not (rn = 6 and due > current_date - interval '190 days')
       then (due + case when rn = 3 and extract(month from due)::int % 4 = 0 then 9 else 0 end)::timestamptz
       else null end,
  case when due <= current_date and not (rn = 6 and due > current_date - interval '190 days')
       then due + case when rn = 3 and extract(month from due)::int % 4 = 0 then 9 else 0 end
       else null end
from months;

-- ── Incidents (mixed states incl. an Awaab's Law damp case) ─────────────────
with me as (select id from auth.users where email = 'bradsdolbs+abode-design-audit2@gmail.com'),
t as (select id, row_number() over (order by created_at, address_line_1) rn
      from public.tenancies where landlord_id in (select id from me))
insert into public.incidents (tenancy_id, title, description, status, category, created_at,
  quote_amount, is_awaabs_law, awaabs_category, hazard_identified_at, investigation_deadline, repair_start_deadline)
select t.id, v.title, v.descr, v.status, v.cat, now() - v.age,
  v.quote, v.awaab, v.acat,
  case when v.awaab then now() - v.age end,
  case when v.awaab then now() - v.age + interval '14 days' end,
  case when v.awaab then now() - v.age + interval '21 days' end
from t join (values
  (1, 'Leaking kitchen tap', 'Dripping constantly, getting worse. Photo attached.', 'quoted', 'plumbing', interval '2 days', 140.00, false, null),
  (2, 'Damp patch in bedroom', 'Black mould spreading on the external wall.', 'in_progress', 'damp_mould', interval '9 days', 380.00, true, 'damp_and_mould'),
  (3, 'Boiler pressure dropping', 'Needs re-pressurising every few days.', 'reported', 'heating', interval '1 day', null, false, null),
  (4, 'Broken window latch', 'Rear bedroom window will not lock.', 'completed', 'windows_doors', interval '30 days', 85.00, false, null),
  (6, 'Faulty extractor fan', 'Bathroom fan stopped working.', 'reported', 'electrical', interval '4 days', null, false, null)
) as v(rn, title, descr, status, cat, age, quote, awaab, acat) on v.rn = t.rn;

-- ── Compliance certificates (valid / expiring in 12 days / expired) ─────────
with me as (select id from auth.users where email = 'bradsdolbs+abode-design-audit2@gmail.com'),
p as (select id, row_number() over (order by created_at, address_line_1) rn
      from public.properties where landlord_id in (select id from me))
insert into public.compliance_certificates (property_id, cert_type, issued_date, expiry_date, issued_by, status)
select p.id, v.ct, v.iss, v.exp, v.by, v.st
from p join (values
  (1, 'gas_safety', current_date - interval '353 days', current_date + 12, 'SafeGas Ltd', 'expiring_soon'),
  (1, 'eicr',       current_date - interval '2 years',  current_date + interval '3 years', 'Volt Check', 'valid'),
  (2, 'gas_safety', current_date - interval '100 days', current_date + interval '265 days', 'SafeGas Ltd', 'valid'),
  (2, 'eicr',       current_date - interval '4 years',  current_date + interval '1 year', 'Volt Check', 'valid'),
  (3, 'gas_safety', current_date - interval '400 days', current_date - interval '35 days', 'HeatSure', 'expired'),
  (3, 'epc',        current_date - interval '9 years',  current_date + interval '1 year', 'EPC North', 'valid'),
  (4, 'gas_safety', current_date - interval '200 days', current_date + interval '165 days', 'SafeGas Ltd', 'valid'),
  (6, 'eicr',       current_date - interval '5 years',  current_date - interval '60 days', 'Volt Check', 'expired'),
  (6, 'gas_safety', current_date - interval '300 days', current_date + interval '65 days', 'HeatSure', 'valid'),
  (8, 'gas_safety', current_date - interval '250 days', current_date + interval '115 days', 'SafeGas Ltd', 'valid')
) as v(rn, ct, iss, exp, by, st) on v.rn = p.rn;

-- Mark onboarding done so the wizard stops gating the dashboard
update public.profiles set onboarding_completed = true, portfolio_size = 12
where id in (select id from auth.users where email = 'bradsdolbs+abode-design-audit2@gmail.com');
