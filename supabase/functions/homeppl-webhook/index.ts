import { serve } from 'https://deno.land/std@0.177.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// Homeppl sends a webhook when a referencing application reaches a terminal state.
// Payload shape (from Homeppl docs):
// {
//   event: 'application.completed' | 'application.failed' | 'application.referred',
//   application_id: string,
//   status: 'passed' | 'failed' | 'conditional' | 'referred',
//   report_url: string | null,
//   completed_at: string (ISO 8601),
//   applicant: { email: string, full_name: string },
// }

const HOMEPPL_WEBHOOK_SECRET = Deno.env.get('HOMEPPL_WEBHOOK_SECRET') ?? ''

function timingSafeEqual(a: string, b: string): boolean {
  const enc = new TextEncoder()
  const ab = enc.encode(a)
  const bb = enc.encode(b)
  if (ab.length !== bb.length) return false
  let diff = 0
  for (let i = 0; i < ab.length; i++) diff |= ab[i] ^ bb[i]
  return diff === 0
}

serve(async (req: Request) => {
  // Homeppl signs webhooks with a shared secret in the X-Homeppl-Signature header
  const signature = req.headers.get('x-homeppl-signature')
  if (!HOMEPPL_WEBHOOK_SECRET || !signature || !timingSafeEqual(signature, HOMEPPL_WEBHOOK_SECRET)) {
    return new Response('Unauthorized', { status: 401 })
  }

  let payload: Record<string, unknown>
  try {
    payload = await req.json()
  } catch {
    return new Response('Bad Request', { status: 400 })
  }

  const { event, application_id, status, report_url, completed_at } = payload as {
    event: string
    application_id: string
    status: string
    report_url: string | null
    completed_at: string
  }

  if (!application_id || !event) {
    return new Response('Missing fields', { status: 400 })
  }

  // Map Homeppl status to our internal status
  const internalStatus: Record<string, string> = {
    passed:      'passed',
    failed:      'failed',
    conditional: 'conditional',
    referred:    'in_progress', // needs manual review
  }
  const referencingStatus = internalStatus[status] ?? 'in_progress'

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
  )

  const { error } = await supabase
    .from('tenancies')
    .update({
      referencing_status:    referencingStatus,
      homeppl_report_url:    report_url ?? null,
      referencing_completed_at: completed_at,
      referencing_result:    payload,
    })
    .eq('homeppl_application_id', application_id)

  if (error) {
    console.error('Supabase update error:', error)
    return new Response('Internal error', { status: 500 })
  }

  return new Response('OK', { status: 200 })
})
