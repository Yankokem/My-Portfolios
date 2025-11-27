// In supabase/functions/update-employee/index.ts

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// CORS headers are essential for it to be called from the browser
export const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

// Define the shape of the data we expect
interface UpdateUserRequest {
  id: string; // ID of the user to update
  first_name?: string;
  last_name?: string;
  role?: string;
  contact?: string;
  password?: string; // Optional new password
}

serve(async (req) => {
  // Handle the OPTIONS "preflight" request
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    // 1. CREATE A CLIENT FOR THE *CALLING USER* (the admin)
    const authHeader = req.headers.get("Authorization")!;
    const supabaseClient = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_ANON_KEY") ?? "",
      { global: { headers: { Authorization: authHeader } } }
    );

    // 2. CHECK IF THE CALLING USER IS AN 'admin'
    const { data: { user } } = await supabaseClient.auth.getUser();
    if (!user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), { status: 401, headers: corsHeaders });
    }

    const { data: profile, error: profileError } = await supabaseClient
      .from("users_profile")
      .select("role")
      .eq("id", user.id)
      .single();

    if (profileError || profile?.role !== "admin") {
      return new Response(JSON.stringify({ error: "Forbidden: Not an admin" }), { status: 403, headers: corsHeaders });
    }

    // 3. USER IS AN ADMIN. GET THE DATA TO UPDATE
    const updateData: UpdateUserRequest = await req.json();
    const { id, password, ...profileData } = updateData; // Separate password from profile data

    if (!id) {
      return new Response(JSON.stringify({ error: "User ID is required" }), { status: 400, headers: corsHeaders });
    }

    // 4. CREATE THE *SERVICE ROLE* CLIENT
    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    );

    // 5. UPDATE THE DATA IN 'users_profile'
    //    We only update the fields that were passed in profileData
    const { error: profileUpdateError } = await supabaseAdmin
      .from('users_profile')
      .update(profileData)
      .eq('id', id);

    if (profileUpdateError) {
      throw new Error(`Profile update error: ${profileUpdateError.message}`);
    }

    // 6. OPTIONALLY, UPDATE THE PASSWORD
    if (password) {
      const { error: authUpdateError } = await supabaseAdmin.auth.admin.updateUserById(
        id,
        { password: password }
      );

      if (authUpdateError) {
        throw new Error(`Password update error: ${authUpdateError.message}`);
      }
    }

    // Success!
    return new Response(JSON.stringify({ message: "User updated successfully" }), {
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