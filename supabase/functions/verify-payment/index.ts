// Supabase Edge Function: Verify Payment
// Deploy with: supabase functions deploy verify-payment

import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  // Handle CORS preflight requests
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const { reference } = await req.json()

    // Validate input
    if (!reference) {
      return new Response(
        JSON.stringify({ 
          success: false, 
          message: 'Missing required field: reference' 
        }),
        { 
          status: 400, 
          headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
        }
      )
    }

    // Get Paystack secret key from environment
    const paystackSecretKey = Deno.env.get('PAYSTACK_SECRET_KEY')
    if (!paystackSecretKey) {
      throw new Error('PAYSTACK_SECRET_KEY not configured')
    }

    // Verify transaction with Paystack
    const paystackResponse = await fetch(
      `https://api.paystack.co/transaction/verify/${reference}`,
      {
        method: 'GET',
        headers: {
          'Authorization': `Bearer ${paystackSecretKey}`,
        }
      }
    )

    const paystackData = await paystackResponse.json()

    if (!paystackData.status) {
      return new Response(
        JSON.stringify({ 
          success: false, 
          message: paystackData.message || 'Payment verification failed' 
        }),
        { 
          status: 400, 
          headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
        }
      )
    }

    const transactionData = paystackData.data
    const isSuccessful = transactionData.status === 'success'

    // Initialize Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const supabase = createClient(supabaseUrl, supabaseServiceKey)

    // Update order based on payment status
    if (isSuccessful) {
      const orderId = transactionData.metadata?.order_id

      if (orderId) {
        await supabase
          .from('orders')
          .update({ 
            payment_status: 'completed',
            status: 'confirmed',
            updated_at: new Date().toISOString()
          })
          .eq('id', orderId)
      }
    } else {
      // Payment failed
      const orderId = transactionData.metadata?.order_id

      if (orderId) {
        await supabase
          .from('orders')
          .update({ 
            payment_status: 'failed',
            updated_at: new Date().toISOString()
          })
          .eq('id', orderId)
      }
    }

    return new Response(
      JSON.stringify({
        success: true,
        status: transactionData.status,
        amount: transactionData.amount / 100, // Convert from kobo to KES
        reference: transactionData.reference,
        message: isSuccessful ? 'Payment verified successfully' : 'Payment failed'
      }),
      { 
        headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
      }
    )

  } catch (error) {
    console.error('Error verifying payment:', error)
    return new Response(
      JSON.stringify({ 
        success: false, 
        message: error.message || 'Internal server error' 
      }),
      { 
        status: 500, 
        headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
      }
    )
  }
})
