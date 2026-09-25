// Supabase Edge Function — flexpaie-pay
// Déployer avec : supabase functions deploy flexpaie-pay
//
// Cette fonction sert d'intermédiaire sécurisé entre l'app Flutter et Flexpaie.
// La clé secrète marchande ne quitte JAMAIS le serveur.
//
// Variables d'environnement requises (supabase secrets set) :
//   FLEXPAIE_SECRET_KEY=...
//   FLEXPAIE_API_URL=https://api.flexpaie.com/v1

import { serve } from 'https://deno.land/std@0.208.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const url = new URL(req.url)
    const path = url.pathname.split('/').filter(Boolean)

    // POST /flexpaie-pay — Initier un paiement
    if (req.method === 'POST' && path.length === 1) {
      return await handleInitPayment(req)
    }

    // GET /flexpaie-pay/status/:transactionId — Vérifier statut
    if (req.method === 'GET' && path[1] === 'status' && path[2]) {
      return await handleCheckStatus(path[2])
    }

    // POST /flexpaie-pay/refund — Rembourser
    if (req.method === 'POST' && path[1] === 'refund') {
      return await handleRefund(req)
    }

    return new Response(
      JSON.stringify({ error: 'Route not found' }),
      { status: 404, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  } catch (error) {
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})

async function handleInitPayment(req: Request) {
  const body = await req.json()
  const {
    booking_id, amount, currency = 'USD',
    description, client_email, client_phone,
    callback_url, return_url, merchant_code
  } = body

  if (!booking_id || !amount || !client_email) {
    return new Response(
      JSON.stringify({ error: 'Missing required fields' }),
      { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }

  const secretKey = Deno.env.get('FLEXPAIE_SECRET_KEY')
  const apiUrl = Deno.env.get('FLEXPAIE_API_URL') || 'https://api.flexpaie.com/v1'

  // Appel à l'API Flexpaie
  const flexpaieRes = await fetch(`${apiUrl}/payment/initiate`, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${secretKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      merchant_code,
      order_id: booking_id,
      amount,
      currency,
      description,
      customer_email: client_email,
      customer_phone: client_phone,
      callback_url,
      return_url,
    }),
  })

  if (!flexpaieRes.ok) {
    const err = await flexpaieRes.json()
    return new Response(
      JSON.stringify({ error: 'Flexpaie API error', details: err }),
      { status: flexpaieRes.status, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }

  const data = await flexpaieRes.json()

  // Enregistrer la transaction en base
  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
  )
  await supabase.from('transactions').insert({
    id: data.transaction_id,
    booking_id,
    amount,
    currency,
    status: 'pending',
    payment_url: data.payment_url,
    provider: 'flexpaie',
  })

  return new Response(
    JSON.stringify({
      transaction_id: data.transaction_id,
      payment_url: data.payment_url,
      status: 'pending',
    }),
    { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
  )
}

async function handleCheckStatus(transactionId: string) {
  const secretKey = Deno.env.get('FLEXPAIE_SECRET_KEY')
  const apiUrl = Deno.env.get('FLEXPAIE_API_URL') || 'https://api.flexpaie.com/v1'

  const flexpaieRes = await fetch(`${apiUrl}/payment/status/${transactionId}`, {
    headers: { 'Authorization': `Bearer ${secretKey}` },
  })

  const data = await flexpaieRes.json()

  // Mettre à jour le statut en base si nécessaire
  if (data.status === 'completed') {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    )
    await supabase.from('transactions')
      .update({ status: 'completed', completed_at: new Date().toISOString() })
      .eq('id', transactionId)

    // Confirmer la réservation
    await supabase.from('bookings')
      .update({ status: 'confirmed', payment_status: 'completed' })
      .eq('payment_transaction_id', transactionId)
  }

  return new Response(
    JSON.stringify(data),
    { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
  )
}

async function handleRefund(req: Request) {
  const { transaction_id } = await req.json()
  const secretKey = Deno.env.get('FLEXPAIE_SECRET_KEY')
  const apiUrl = Deno.env.get('FLEXPAIE_API_URL') || 'https://api.flexpaie.com/v1'

  const flexpaieRes = await fetch(`${apiUrl}/payment/refund`, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${secretKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ transaction_id }),
  })

  const data = await flexpaieRes.json()
  return new Response(
    JSON.stringify(data),
    {
      status: flexpaieRes.status,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    }
  )
}
