-- GoCardless: store the billing request id on the tenancy so the webhook can
-- link mandates.created / billing_requests.fulfilled events back to the right
-- tenancy deterministically (previously matched "any tenancy without a
-- mandate", which breaks with >1 pending mandate).

alter table public.tenancies
  add column if not exists gc_billing_request_id text;

create index if not exists tenancies_gc_billing_request_id_idx
  on public.tenancies (gc_billing_request_id)
  where gc_billing_request_id is not null;
