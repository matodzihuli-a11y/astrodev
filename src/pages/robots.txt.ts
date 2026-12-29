import type { APIRoute } from 'astro';

export const prerender = false;

export const GET: APIRoute = ({ url }) => new Response(
	[
		'User-agent: *',
		'Allow: /',
		'Disallow: /admin/',
		`Sitemap: ${new URL('/sitemap.xml', url.origin).href}`,
		'',
	].join('\n'),
	{
		headers: {
			'Content-Type': 'text/plain; charset=utf-8',
		},
	}
);
