# Partner integration (Silver Saints model)

How a supply-side partner (a contractor org that dispatches its own
technicians through an external system such as Salesforce Field Service)
plugs into Abode. Three pieces:

1. **Time-based pricing** — estimate up front, final charge on completion.
2. **Outbound job-lead email** — new jobs land in the partner's intake inbox
   (e.g. Salesforce Email-to-Case) with no manual re-entry.
3. **Inbound webhook** — the partner's system pushes status/price updates
   back into Abode.

Nothing here is Silver-Saints-specific: every partner is configured per
contractor account.

---

## 1. Provisioning a partner

A partner is a normal, **approved** contractor account with partner fields
set on its `contractor_details` row. An admin provisions it in one call
(Supabase SQL editor, or any admin session):

```sql
select admin_generate_partner_key(
  '<contractor profile uuid>',
  'cases@partner-domain.co.uk'   -- their Email-to-Case intake address
);
```

This marks the contractor as a partner, stores the lead inbox, and returns
the **plaintext API key once** (`abode_pk_…`). Only a SHA-256 hash is stored;
re-running the call rotates the key. Hand the key to the partner over a
secure channel.

The partner's **service areas** (postcode prefixes on their contractor
profile) control which jobs they get leads for — same matching as the in-app
job pool.

## 2. Time-based pricing (estimate → final charge)

`incidents` now carries:

| column | meaning |
|---|---|
| `pricing_model` | `'fixed'` (default) or `'time_based'` |
| `estimate_low` / `estimate_high` | rough range shown to tenant/landlord up front |
| `final_charge` | actual amount billed, set on completion |

Billing is server-side: the `calculate_payout` trigger computes
`platform_fee` / `contractor_payout` from `COALESCE(final_charge,
quote_amount)` at `platform_fee_pct` (default **4.5%**). A time-based job
proceeds on `quote_amount = estimate_low`; once `final_charge` is written it
supersedes the estimate everywhere downstream (payout release, disputes,
history) with no other code involved.

In-app: contractors pick *Fixed price* or *Time-based estimate* when
quoting, and are prompted for the final charge when marking a time-based job
complete. The landlord is notified of the final charge.

## 3. Outbound job-lead email

When a landlord approves a maintenance request, the app calls the
`partner-lead-email` edge function. It emails every partner whose service
area covers the property postcode — via Resend, from
`Abode Jobs <noreply@useabode.co.uk>` — and logs each send in
`partner_leads` (send-once per partner+job, so re-approvals don't spam).

Subject line (stable, parseable):

```
New job lead — SW1A 1AA — Boiler not heating [Job 6f1e…-uuid]
```

Body is a label/value table: **Job ID, Title, Category, Emergency, Property
address, Reported (ISO 8601), Requested visit window, Description, Photos**
(links). Email-to-Case field-mapping rules can parse these labels directly;
the Job ID also appears in the subject and footer.

## 4. Inbound webhook — `partner-job-update`

```
PATCH https://<project>.supabase.co/functions/v1/partner-job-update/{job_id}
POST  https://<project>.supabase.co/functions/v1/partner-job-update
```

Auth (either header):

```
X-Api-Key: abode_pk_…
Authorization: Bearer abode_pk_…
```

Body — all fields optional, but at least one of `status` /
`estimate_low` / `estimate_high` / `final_charge` is required
(`job_id` required when not in the path):

```json
{
  "job_id":        "6f1e0d2c-…",
  "status":        "quoted",
  "estimate_low":  120,
  "estimate_high": 240,
  "final_charge":  185.50
}
```

Behaviour:

- **`status: "quoted"`** with an estimate — submits the partner's estimate.
  If the job is still unassigned and this partner received the lead email,
  it also claims the job (assigns `contractor_id`). Landlord gets the same
  "estimate received" notification an in-app quote produces.
- **`status: "in_progress"`** — technician on site / work started.
- **`status: "completed"`** — marks the contractor side complete (job goes
  fully `completed` once the tenant confirms, exactly like the in-app flow);
  send `final_charge` with it for time-based jobs. Tenant is asked to
  confirm, landlord is told the final charge.
- **`final_charge` alone** — updates billing; fee/payout recompute
  server-side; landlord notified.

Responses: `200 {ok, job}` on success; `400` bad input; `401` bad key;
`403` job not routed/assigned to this partner; `404` unknown job;
`409` invalid status transition (e.g. quoting a completed job).

### Calling it from Salesforce / Zapier

- **Zapier**: trigger "Record updated in Salesforce" → action "Webhooks by
  Zapier / Custom Request" → method `POST`, the URL above, `X-Api-Key`
  header, JSON body mapped from the Salesforce record (store the Abode Job
  ID on the Case when ingesting the lead email).
- **Salesforce Flow**: an HTTP Callout action (Named Credential holding the
  API key header) hitting the same endpoint — no Zapier needed.

No Zapier app or native Salesforce integration is required on Abode's side;
this endpoint is the whole surface.

## 5. Browser access for partner back office

Decision (Aug 2026): **shared partner login MVP**. The Flutter web build at
app.useabode.co.uk already gives the contractor role full browser access, so
partner back-office staff (customer service, aftersales, credit control) use
the partner's contractor account in a browser. Multi-user partner org
accounts (separate staff logins mapped to one contractor identity) are
deliberately deferred until the partnership signs.

## Deployment checklist

- [ ] Apply `supabase/migrations/016_partner_integration.sql`
- [ ] `supabase functions deploy partner-lead-email partner-job-update`
- [ ] `RESEND_API_KEY` secret present (already used by invitation emails)
- [ ] Provision the partner (§1) and send them the key + this doc's §4
- [ ] Partner adds `noreply@useabode.co.uk` to their Email-to-Case allowlist
