// In supabase/functions/create-user/index.ts

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

export const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

// ... (interface is the same) ...
interface NewUserRequest {
  email: string;
  password?: string;
  first_name: string;
  last_name: string;
  role: string;
  contact?: string;
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    // 1. Check if admin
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
    const { data: profile, error: profileError } = await supabaseClient
      .from("users_profile")
      .select("role")
      .eq("id", user.id)
      .single();
    if (profileError || profile?.role !== "admin") {
      return new Response(JSON.stringify({ error: "Forbidden: Not an admin" }), { status: 403, headers: corsHeaders });
    }
    
    // 2. Get new user data
    const newUser: NewUserRequest = await req.json();

    // 3. Create Admin Client
    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    );

    // --- 4. NEW: VALIDATION STEP ---
    // Check if contact number is provided and is already in use
    if (newUser.contact && newUser.contact.trim() !== '') {
      const { data: existingContact, error: contactError } = await supabaseAdmin
        .from('users_profile')
        .select('id')
        .eq('contact', newUser.contact.trim())
        .maybeSingle(); // Use maybeSingle to not error if it's null

      if (contactError) {
        throw new Error(`Contact check error: ${contactError.message}`);
      }
      
      if (existingContact) {
        // If we found a user, return a user-friendly error
        return new Response(JSON.stringify({ error: "This contact number is already in use." }), {
          status: 400, // 400 Bad Request
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        });
      }
    }
    // --- END OF NEW VALIDATION ---

    // 5. Create the new auth user
    // (This will still catch the duplicate email for us)
    const { data: newUserData, error: createError } = await supabaseAdmin.auth.admin.createUser({
      email: newUser.email,
      password: newUser.password,
      email_confirm: true,
      user_metadata: {
        first_name: newUser.first_name,
        last_name: newUser.last_name,
        role: newUser.role,
        contact: newUser.contact,
      },
    });

    if (createError) {
      // This will now properly catch the "duplicate email" error
      // and pass its specific message.
      return new Response(JSON.stringify({ error: createError.message }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    // 6. Success
    return new Response(JSON.stringify(newUserData), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 201,
    });

  } catch (e) {
    return new Response(JSON.stringify({ error: e.message }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});