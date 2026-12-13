import { createClient } from '@supabase/supabase-js';

export function createSupabaseClient(url: string | undefined, key: string | undefined) {
	if (!url || !key) return null;

	return createClient(url, key, {
		auth: {
			persistSession: true,
			autoRefreshToken: true,
			detectSessionInUrl: true,
		},
	});
}

export const supabase = createSupabaseClient(
	import.meta.env.PUBLIC_SUPABASE_URL,
	import.meta.env.PUBLIC_SUPABASE_PUBLISHABLE_KEY,
);
