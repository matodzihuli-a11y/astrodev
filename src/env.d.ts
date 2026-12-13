/// <reference types="astro/client" />

declare namespace Cloudflare {
	interface Env {
		SUPABASE_URL?: string;
		SUPABASE_ANON_KEY?: string;
		PUBLIC_SUPABASE_URL?: string;
		PUBLIC_SUPABASE_PUBLISHABLE_KEY?: string;
	}
}
