import { defineConfig, triggers } from "cf/config";

export default defineConfig({
	worker: {
		name: "edugrind-bursary-discovery",
		compatibilityDate: "2026-12-13",
		entrypoint: "index.js",
		triggers: [
			triggers.scheduled({
				schedule: "0 4 * * *",
			}),
			triggers.scheduled({
				schedule: "*/10 * * * *",
			}),
		],
	},
});
