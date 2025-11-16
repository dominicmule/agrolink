// Supabase Edge Function: Initialize Payment
// Deploy with: supabase functions deploy initialize-payment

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
    const { orderId, amount, phone } = await req.json()

    // Validate inputs
    if (!orderId || !amount || !phone) {
      return new Response(
        JSON.stringify({ 
          success: false, 
          message: 'Missing required fields: orderId, amount, phone' 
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

    // Initialize Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const supabase = createClient(supabaseUrl, supabaseServiceKey)

    // Fetch order details
    const { data: order, error: orderError } = await supabase
      .from('orders')
      .select('*, listings!inner(farmer_id)')
      .eq('id', orderId)
      .single()

    if (orderError || !order) {
      return new Response(
        JSON.stringify({ 
          success: false, 
          message: 'Order not found' 
        }),
        { 
          status: 404, 
          headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
        }
      )
    }

    // Fetch retailer details for email
    const { data: retailer } = await supabase
      .from('users')
      .select('phone, first_name, last_name')
      .eq('id', order.retailer_id)
      .single()

    // Generate unique reference
    const reference = `AGR-${orderId.substring(0, 8)}-${Date.now()}`

    // Initialize Paystack transaction
    const paystackResponse = await fetch('https://api.paystack.co/transaction/initialize', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${paystackSecretKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        amount: Math.round(amount * 100), // Convert to kobo/cents
        email: `${phone.replace('+', '')}@agrolink.app`, // Paystack requires email
        currency: 'KES',
        reference: reference,
        channels: ['mobile_money'], // M-Pesa only
        metadata: {
          order_id: orderId,
          retailer_id: order.retailer_id,
          farmer_id: order.farmer_id,
          phone: phone,
          custom_fields: [
            {
              display_name: "Order ID",
              variable_name: "order_id",
              value: orderId
            },
            {
              display_name: "Phone Number",
              variable_name: "phone",
              value: phone
            }
          ]
        }
      })
    })

    const paystackData = await paystackResponse.json()

    if (!paystackData.status) {
      return new Response(
        JSON.stringify({ 
          success: false, 
          message: paystackData.message || 'Payment initialization failed' 
        }),
        { 
          status: 400, 
          headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
        }
      )
    }

    // Update order with payment reference
    await supabase
      .from('orders')
      .update({ 
        payment_reference: reference,
        payment_status: 'processing',
        updated_at: new Date().toISOString()
      })
      .eq('id', orderId)

    return new Response(
      JSON.stringify({
        success: true,
        authorization_url: paystackData.data.authorization_url,
        access_code: paystackData.data.access_code,
        reference: reference,
        message: 'Payment initialized successfully'
      }),
      { 
        headers: { ...corsHeaders, 'Content-Type': 'application/json' } 
      }
    )

  } catch (error) {
    console.error('Error initializing payment:', error)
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
