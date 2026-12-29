import type { APIRoute } from 'astro';

export const prerender = false;

const publicRoutes = [
	'/',
	'/about/',
	'/application-dates/',
	'/aps-calculator/',
	'/bursaries/',
	'/careers/',
	'/careers/compare/',
	'/careers/courses/',
	'/careers/interests/',
	'/careers/occupations/',
	'/compare/',
	'/courses/',
	'/hei-institutions/',
	'/resources/',
	'/starter-jobs/',
	'/study-costs/',
	'/tvet-colleges/',
	'/universities/',
];

export const GET: APIRoute = ({ url }) => {
	const escapeXml = (value: string) => value
		.replaceAll('&', '&amp;')
		.replaceAll('<', '&lt;')
		.replaceAll('>', '&gt;')
		.replaceAll('"', '&quot;')
		.replaceAll("'", '&apos;');
	const urls = publicRoutes
		.map((path) => {
			const location = escapeXml(new URL(path, url.origin).href);
			const priority = path === '/' ? '1.0' : [
				'/universities/',
				'/aps-calculator/',
				'/bursaries/',
				'/starter-jobs/',
			].includes(path) ? '0.9' : '0.7';
			return `  <url><loc>${location}</loc><changefreq>weekly</changefreq><priority>${priority}</priority></url>`;
		})
		.join('\n');

	return new Response(
		`<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${urls}\n</urlset>`,
		{
			headers: {
				'Content-Type': 'application/xml; charset=utf-8',
			},
		}
	);
};
