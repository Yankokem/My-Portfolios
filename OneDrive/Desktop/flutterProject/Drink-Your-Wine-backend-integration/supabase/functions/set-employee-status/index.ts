// In supabase/functions/set-employee-status/index.ts

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

export const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

interface SetStatusRequest {
  user_id: string; // ID of the user to update
  status: 'active' | 'inactive'; // The new status
}

serve(async (req) => {
  // Handle the OPTIONS "preflight" request
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    // 1. CHECK IF THE CALLING USER IS AN 'admin'
    const authHeader = req.headers.get("Authorization")!;
    const supabaseClient = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_ANON_KEY") ?? "",
      { global: { headers: { Authorization: authHeader } } }
    );

    const { data: { user } } = await supabaseClient.auth.getUser();
    if (!user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), { status: 401, headers: corsHeaders });
    }

    // We can call our SQL function, which is now secure
    const { data: role, error: rpcError } = await supabaseClient.rpc('get_my_role');
    if (rpcError || role !== 'admin') {
      return new Response(JSON.stringify({ error: "Forbidden: Not an admin" }), { status: 403, headers: corsHeaders });
    }

    // 2. USER IS AN ADMIN. GET THE DATA TO UPDATE
    const { user_id, status }: SetStatusRequest = await req.json();

    if (!user_id || !status || (status !== 'active' && status !== 'inactive')) {
      return new Response(JSON.stringify({ error: "user_id and a valid status ('active' or 'inactive') are required" }), { status: 400, headers: corsHeaders });
    }

    // 3. CREATE THE *SERVICE ROLE* CLIENT
    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    );

    // 4. UPDATE THE 'users_profile' TABLE
    const { error: profileUpdateError } = await supabaseAdmin
      .from('users_profile')
      .update({ account_status: status })
      .eq('id', user_id);

    if (profileUpdateError) {
      throw new Error(`Profile update error: ${profileUpdateError.message}`);
    }

    // 5. UPDATE THE AUTH USER'S LOGIN STATUS
    // We will "ban" them by setting a 'ban_until' date
    let banUntil;
    if (status === 'inactive') {
      // Set ban to 100 years from now (effectively permanent)
      banUntil = new Date(Date.now() + 100 * 365 * 24 * 60 * 60 * 1000).toISOString();
    } else {
      // 'none' is the Supabase SDK keyword to remove a ban
      banUntil = 'none';
    }

    const { error: authUpdateError } = await supabaseAdmin.auth.admin.updateUserById(
      user_id,
      { ban_until: banUntil }
    );

    if (authUpdateError) {
      throw new Error(`Auth update (ban) error: ${authUpdateError.message}`);
    }

    // Success!
    return new Response(JSON.stringify({ message: `User status set to ${status}` }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 200,
    });

  } catch (e) {
    return new Response(JSON.stringify({ error: e.message }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});