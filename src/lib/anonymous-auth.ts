import { supabase } from './supabase';

export async function getEduGrindGuest(captchaToken?: string) {
	if (!supabase) throw new Error('Supabase is not configured');

	const { data: sessionResult, error: sessionError } = await supabase.auth.getSession();
	if (sessionError) throw sessionError;
	if (sessionResult.session?.user) return sessionResult.session.user;

	const { data, error } = await supabase.auth.signInAnonymously(
		captchaToken ? { options: { captchaToken } } : undefined,
	);
	if (error) throw error;
	if (!data.user) throw new Error('Could not create an anonymous session');
	return data.user;
}
