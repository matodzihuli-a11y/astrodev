const CACHE_NAME = 'edugrind-shell-v3';
const PAGE_ROUTES = [
	'/',
	'/aps-calculator/',
	'/courses/',
	'/hei-institutions/',
	'/universities/',
	'/tvet-colleges/',
	'/bursaries/',
	'/starter-jobs/',
	'/study-costs/',
	'/careers/',
	'/application-dates/',
	'/compare/',
	'/resources/',
	'/about/',
];
const APP_ROUTES = [
	...PAGE_ROUTES,
	'/manifest.webmanifest',
	'/icons/edugrind-icon.svg',
	'/icons/edugrind-192.png',
	'/icons/edugrind-512.png',
];

self.addEventListener('install', (event) => {
	event.waitUntil(
		caches.open(CACHE_NAME).then(async (cache) => {
			await Promise.allSettled(APP_ROUTES.map((route) =>
				cache.add(route).catch(() => undefined),
			));
			const assets = new Set();
			for (const route of PAGE_ROUTES) {
				const response = await cache.match(new URL(route, self.location.origin));
				if (!response) continue;
				const html = await response.text();
				for (const match of html.matchAll(/(?:href|src)=["']([^"']+)["']/g)) {
					const url = new URL(match[1], self.location.origin);
					if (url.origin === self.location.origin && url.pathname.startsWith('/_astro/')) {
						assets.add(url.href);
					}
				}
			}
			await Promise.allSettled([...assets].map((asset) =>
				cache.add(asset).catch(() => undefined),
			));
		})
			.then(() => self.skipWaiting()),
	);
});

self.addEventListener('activate', (event) => {
	event.waitUntil(
		caches.keys()
			.then((keys) => Promise.all(keys
				.filter((key) => key !== CACHE_NAME)
				.map((key) => caches.delete(key))))
			.then(() => self.clients.claim()),
	);
});

self.addEventListener('fetch', (event) => {
	if (event.request.method !== 'GET' || new URL(event.request.url).origin !== self.location.origin) return;

	if (event.request.mode === 'navigate') {
		event.respondWith(
			fetch(event.request)
				.then((response) => {
					if (response.ok) {
						const copy = response.clone();
						caches.open(CACHE_NAME).then((cache) => cache.put(event.request, copy));
					}
					return response;
				})
				.catch(async () => (await caches.match(event.request)) || (await caches.match('/')) || Response.error()),
		);
		return;
	}

	event.respondWith(
		caches.match(event.request).then(async (cached) => {
			if (cached) return cached;
			const response = await fetch(event.request);
			if (response.ok && response.type === 'basic') {
				const cache = await caches.open(CACHE_NAME);
				await cache.put(event.request, response.clone());
			}
			return response;
		}),
	);
});
