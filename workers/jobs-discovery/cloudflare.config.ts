import { defineConfig, triggers } from "cf/config";

export default defineConfig({
  worker: {
    name: "edugrind-jobs-discovery",
    compatibilityDate: "2026-12-29",
    entrypoint: "index.js",
    triggers: [
      triggers.scheduled({ schedule: "0 5 * * *" }),
      triggers.scheduled({ schedule: "*/10 * * * *" }),
    ],
  },
});
