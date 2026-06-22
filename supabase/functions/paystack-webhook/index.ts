// Supabase Edge Function: Paystack Webhook Handler
// Deploy with: supabase functions deploy paystack-webhook
// Configure webhook URL in Paystack Dashboard: https://your-project.supabase.co/functions/v1/paystack-webhook

import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'
import { createHmac } from "https://deno.land/std@0.168.0/node/crypto.ts"

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type, x-paystack-signature',
}

serve(async (req) => {
  // Handle CORS preflight requests
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // Get Paystack secret key from environment
    const paystackSecretKey = Deno.env.get('PAYSTACK_SECRET_KEY')
    if (!paystackSecretKey) {
      throw new Error('PAYSTACK_SECRET_KEY not configured')
    }

    // Verify webhook signature
    const signature = req.headers.get('x-paystack-signature')
    const body = await req.text()
    
    const hash = createHmac('sha512', paystackSecretKey)
      .update(body)
      .digest('hex')

    if (hash !== signature) {
      return new Response(
        JSON.stringify({ message: 'Invalid signature' }),
        { 
          status: 401, 
          headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
        }
      )
    }

    const event = JSON.parse(body)

    // Initialize Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const supabase = createClient(supabaseUrl, supabaseServiceKey)

    // Handle different event types
    switch (event.event) {
      case 'charge.success':
        // Payment successful
        const successData = event.data
        const successOrderId = successData.metadata?.order_id

        if (successOrderId) {
          await supabase
            .from('orders')
            .update({ 
              payment_status: 'completed',
              status: 'confirmed',
              updated_at: new Date().toISOString()
            })
            .eq('id', successOrderId)

          console.log(`Payment successful for order: ${successOrderId}`)
        }
        break

      case 'charge.failed':
        // Payment failed
        const failedData = event.data
        const failedOrderId = failedData.metadata?.order_id

        if (failedOrderId) {
          await supabase
            .from('orders')
            .update({ 
              payment_status: 'failed',
              updated_at: new Date().toISOString()
            })
            .eq('id', failedOrderId)

          console.log(`Payment failed for order: ${failedOrderId}`)
        }
        break

      case 'transfer.success':
        // Transfer to farmer successful
        const transferData = event.data
        const transferOrderId = transferData.metadata?.order_id

        if (transferOrderId) {
          await supabase
            .from('orders')
            .update({ 
              farmer_paid_at: new Date().toISOString(),
              updated_at: new Date().toISOString()
            })
            .eq('id', transferOrderId)

          console.log(`Farmer payment successful for order: ${transferOrderId}`)
        }
        break

      default:
        console.log(`Unhandled event type: ${event.event}`)
    }

    return new Response(
      JSON.stringify({ message: 'Webhook processed successfully' }),
      { 
        headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
      }
    )

  } catch (error) {
    console.error('Error processing webhook:', error)
    return new Response(
      JSON.stringify({ 
        message: error.message || 'Internal server error' 
      }),
      { 
        status: 500, 
        headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
      }
    )
  }
})
