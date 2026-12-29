const SEARCH_CRON = "0 5 * * *";
const MAX_SEARCH_RESULTS = 8;
const MAX_JOBS_PER_CHECK = 1;
const MAX_ATTEMPTS = 5;

const SUPABASE_HEADERS = (env) => ({
  apikey: env.SUPABASE_SERVICE_ROLE_KEY,
  Authorization: `Bearer ${env.SUPABASE_SERVICE_ROLE_KEY}`,
});

function validateEnvironment(env) {
  for (const name of [
    "PARALLEL_API_KEY",
    "SUPABASE_URL",
    "SUPABASE_SERVICE_ROLE_KEY",
  ]) {
    if (!env[name]) throw new Error(`Missing environment variable: ${name}`);
  }
}

async function supabaseRequest(env, path, options = {}) {
  return fetch(`${env.SUPABASE_URL}/rest/v1/${path}`, {
    ...options,
    headers: {
      ...SUPABASE_HEADERS(env),
      "Content-Type": "application/json",
      ...options.headers,
    },
  });
}

async function parallelRequest(env, path, options = {}) {
  return fetch(`https://api.parallel.ai${path}`, {
    ...options,
    headers: {
      "x-api-key": env.PARALLEL_API_KEY,
      "Content-Type": "application/json",
      ...options.headers,
    },
  });
}

async function searchJobPages(env) {
  const searches = [
    'South Africa "no experience required" jobs closing date',
    'South Africa graduate programme jobs closing date',
    'South Africa student jobs closing date',
    'South Africa learnership closing date',
    'South Africa apprenticeship closing date',
    'South Africa entry level jobs closing date',
    'remote "no experience" jobs worldwide closing date',
    'remote graduate jobs South Africa eligible closing date',
  ];
  const response = await parallelRequest(env, "/v1/search", {
    method: "POST",
    body: JSON.stringify({
      objective:
        "Find genuine current job opportunity pages located in South Africa, " +
        "or remote roles that explicitly allow applicants based in South Africa. " +
        "Prioritise employer, government, university and established recruitment " +
        "websites. Only find starter roles that expressly state no experience, " +
        "graduate, student, learnership, apprentice or entry-level eligibility, " +
        "and that publish a closing date.",
      search_queries: searches,
      mode: "fast",
      advanced_settings: { max_results: MAX_SEARCH_RESULTS },
    }),
  });
  if (!response.ok) {
    throw new Error(
      `Parallel Search error ${response.status}: ${await response.text()}`
    );
  }
  const data = await response.json();
  return (data.results || []).slice(0, MAX_SEARCH_RESULTS);
}

function extractionSchema() {
  return {
    type: "json",
    json_schema: {
      type: "object",
      properties: {
        jobs: {
          type: "array",
          items: {
            type: "object",
            properties: {
              title: { type: "string" },
              company: { type: ["string", "null"] },
              location: { type: ["string", "null"] },
              country: { type: ["string", "null"] },
              is_remote: { type: "boolean" },
              remote_scope: { type: ["string", "null"] },
              job_type: { type: ["string", "null"] },
              experience_text: {
                type: "string",
                description:
                  "Quote the exact eligibility phrase stating no experience, " +
                  "graduate, student, learnership, apprentice or entry level.",
              },
              description: { type: ["string", "null"] },
              requirements: { type: ["string", "null"] },
              application_url: { type: ["string", "null"] },
              closing_date: {
                type: "string",
                description: "Explicit job closing date as YYYY-MM-DD.",
              },
              salary_text: { type: ["string", "null"] },
            },
            required: [
              "title", "company", "location", "country", "is_remote",
              "remote_scope", "job_type", "experience_text", "description",
              "requirements", "application_url", "closing_date", "salary_text",
            ],
            additionalProperties: false,
          },
        },
      },
      required: ["jobs"],
      additionalProperties: false,
    },
  };
}

async function createExtractionTask(env, page) {
  const excerpt = Array.isArray(page.excerpts)
    ? page.excerpts.map((item) =>
        typeof item === "string" ? item : item.text || ""
      ).join("\n")
    : typeof page.excerpts === "string"
      ? page.excerpts
      : page.snippet || "";
  const today = new Date().toISOString().slice(0, 10);
  const response = await parallelRequest(env, "/v1/tasks/runs", {
    method: "POST",
    body: JSON.stringify({
      input: {
        instructions:
          `Research the supplied source page today (${today}) and extract only ` +
          "genuine starter-job opportunities. Include a job only when its text " +
          "explicitly says no experience is needed/required, graduate job, " +
          "student job, learnership, apprentice/apprenticeship, or entry-level. " +
          "The job must be based in South Africa, or explicitly permit fully " +
          "remote work from South Africa. Do not include hybrid or overseas-only " +
          "roles unless South African remote applicants are expressly allowed. " +
          "Require an explicit closing date later than today; do not infer a " +
          "deadline from age, always-open wording, or a missing value. Convert " +
          "the verified closing date to YYYY-MM-DD. Quote the exact starter " +
          "eligibility phrase in experience_text. Do not invent salary, location, " +
          "experience, dates or remote eligibility. Return an empty jobs array " +
          "when no opportunity meets every condition.",
        source_url: page.url,
        page_title: page.title || "",
        search_excerpt: excerpt,
      },
      processor: "core",
      task_spec: { output_schema: extractionSchema() },
    }),
  });
  if (!response.ok) {
    throw new Error(
      `Parallel Task creation error ${response.status}: ${await response.text()}`
    );
  }
  return response.json();
}

function safeHttpUrl(value) {
  if (typeof value !== "string" || !value.trim()) return null;
  try {
    const url = new URL(value);
    return ["http:", "https:"].includes(url.protocol) ? url.href : null;
  } catch {
    return null;
  }
}

function validFutureDate(value) {
  if (typeof value !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    return null;
  }
  const date = new Date(`${value}T00:00:00Z`);
  if (Number.isNaN(date.getTime()) || date.toISOString().slice(0, 10) !== value) {
    return null;
  }
  return value > new Date().toISOString().slice(0, 10) ? value : null;
}

function isStarterEvidence(value) {
  if (typeof value !== "string") return false;
  return /\b(no\s+experience(?:\s+(?:is\s+)?(?:needed|required|necessary))?|graduate\s+(?:job|programme|program|role|position)|student\s+job|learnership|apprentice|apprenticeship|entry[- ]level)\b/i.test(
    value
  );
}

function isEligibleLocation(item) {
  const country = String(item.country || "").toLowerCase();
  const location = String(item.location || "").toLowerCase();
  const scope = String(item.remote_scope || "").toLowerCase();
  const southAfrica =
    /\b(south africa|rsa|za)\b/.test(country) ||
    /\b(south africa|rsa)\b/.test(location);
  const remoteFromSouthAfrica =
    item.is_remote === true &&
    /\b(worldwide|global|anywhere|south africa|africa|emea|eligible countries)\b/.test(scope);
  return southAfrica || remoteFromSouthAfrica;
}

async function queueJobPages(env) {
  const pages = await searchJobPages(env);
  const today = new Date().toISOString().slice(0, 10);
  let queued = 0;
  let skipped = 0;

  for (const page of pages) {
    const sourceUrl = safeHttpUrl(page.url);
    if (!sourceUrl || !page.title) {
      skipped++;
      continue;
    }
    const existingResponse = await supabaseRequest(
      env,
      `jobs_discovery_jobs?select=id&source_url=eq.${encodeURIComponent(sourceUrl)}` +
        `&discovery_date=eq.${today}&limit=1`
    );
    if (!existingResponse.ok) {
      throw new Error(`Jobs query failed: ${await existingResponse.text()}`);
    }
    if ((await existingResponse.json()).length) {
      skipped++;
      continue;
    }

    const task = await createExtractionTask(env, { ...page, url: sourceUrl });
    if (!task.run_id) throw new Error("Parallel did not return a Task run ID.");
    const saveResponse = await supabaseRequest(env, "jobs_discovery_jobs", {
      method: "POST",
      headers: { Prefer: "return=minimal" },
      body: JSON.stringify({
        run_id: task.run_id,
        source_url: sourceUrl,
        page_title: page.title,
        discovery_date: today,
      }),
    });
    if (!saveResponse.ok) {
      throw new Error(`Could not save Task run: ${await saveResponse.text()}`);
    }
    queued++;
  }
  return { pages_found: pages.length, tasks_queued: queued, skipped };
}

async function insertExtractedJobs(env, sourceUrl, jobs) {
  const rows = [];
  let rejected = 0;
  for (const item of jobs) {
    const closingDate = validFutureDate(item.closing_date);
    if (
      !item ||
      typeof item.title !== "string" ||
      !item.title.trim() ||
      typeof item.company !== "string" ||
      !item.company.trim() ||
      !closingDate ||
      !isStarterEvidence(item.experience_text) ||
      !isEligibleLocation(item)
    ) {
      rejected++;
      continue;
    }
    rows.push({
      title: item.title.trim(),
      company: item.company.trim(),
      location: typeof item.location === "string" ? item.location.trim() : null,
      country: typeof item.country === "string" && item.country.trim()
        ? item.country.trim()
        : item.is_remote ? "Remote" : "South Africa",
      is_remote: item.is_remote === true,
      remote_scope:
        typeof item.remote_scope === "string" ? item.remote_scope.trim() : null,
      job_type:
        typeof item.job_type === "string" && item.job_type.trim()
          ? item.job_type.trim()
          : "Starter job",
      experience_text: item.experience_text.trim().slice(0, 1000),
      description:
        typeof item.description === "string"
          ? item.description.slice(0, 10000)
          : null,
      requirements:
        typeof item.requirements === "string"
          ? item.requirements.slice(0, 10000)
          : null,
      application_url: safeHttpUrl(item.application_url) || sourceUrl,
      source_url: sourceUrl,
      source_domain: new URL(sourceUrl).hostname,
      closing_date: closingDate,
      salary_text:
        typeof item.salary_text === "string" ? item.salary_text.slice(0, 500) : null,
      review_status: "pending",
      is_active: true,
      last_verified_at: new Date().toISOString(),
      discovered_at: new Date().toISOString(),
    });
  }
  if (!rows.length) return { inserted: 0, rejected };

  const response = await supabaseRequest(env, "starter_jobs", {
    method: "POST",
    headers: { Prefer: "resolution=ignore-duplicates,return=minimal" },
    body: JSON.stringify(rows),
  });
  if (!response.ok) {
    throw new Error(`Starter job insert failed: ${await response.text()}`);
  }
  return { inserted: rows.length, rejected };
}

async function processPendingTasks(env) {
  const response = await supabaseRequest(
    env,
    "jobs_discovery_jobs?select=*&status=eq.queued" +
      `&attempts=lt.${MAX_ATTEMPTS}&order=created_at.asc&limit=${MAX_JOBS_PER_CHECK}`
  );
  if (!response.ok) throw new Error("Could not retrieve queued Task runs.");
  const jobs = await response.json();
  let completed = 0;
  let inserted = 0;
  let rejected = 0;
  let failed = 0;

  for (const job of jobs) {
    try {
      const statusResponse = await parallelRequest(
        env,
        `/v1/tasks/runs/${encodeURIComponent(job.run_id)}`
      );
      if (!statusResponse.ok) throw new Error("Could not retrieve Task status.");
      const taskStatus = await statusResponse.json();
      if (["failed", "cancelled"].includes(taskStatus.status)) {
        throw new Error(`Parallel Task ended: ${taskStatus.status}`);
      }
      if (taskStatus.status !== "completed") continue;

      const resultResponse = await parallelRequest(
        env,
        `/v1/tasks/runs/${encodeURIComponent(job.run_id)}/result`
      );
      if (!resultResponse.ok) throw new Error("Could not retrieve Task result.");
      const result = await resultResponse.json();
      const content = result.output?.content;
      const extracted = typeof content === "string" ? JSON.parse(content) : content;
      if (!Array.isArray(extracted?.jobs)) {
        throw new Error("Task result did not contain a jobs array.");
      }
      const insertion = await insertExtractedJobs(env, job.source_url, extracted.jobs);
      inserted += insertion.inserted;
      rejected += insertion.rejected;
      const updateResponse = await supabaseRequest(
        env,
        `jobs_discovery_jobs?id=eq.${job.id}`,
        {
          method: "PATCH",
          body: JSON.stringify({
            status: "completed",
            result_count: extracted.jobs.length,
            completed_at: new Date().toISOString(),
            last_error: null,
          }),
        }
      );
      if (!updateResponse.ok) throw new Error("Could not complete discovery job.");
      completed++;
    } catch (error) {
      console.error("Jobs task processing failed:", job.run_id, error);
      const attempts = Number(job.attempts || 0) + 1;
      await supabaseRequest(env, `jobs_discovery_jobs?id=eq.${job.id}`, {
        method: "PATCH",
        body: JSON.stringify({
          attempts,
          status: attempts >= MAX_ATTEMPTS ? "failed" : "queued",
          last_error: String(error.message).slice(0, 1000),
        }),
      });
      failed++;
    }
  }
  return { jobs_checked: jobs.length, tasks_completed: completed, inserted, rejected, failed };
}

async function runDiscovery(env, runSearch = false) {
  validateEnvironment(env);
  return runSearch
    ? { search: await queueJobPages(env), processing: null }
    : { search: null, processing: await processPendingTasks(env) };
}

export default {
  async scheduled(controller, env, ctx) {
    ctx.waitUntil(
      runDiscovery(env, controller.cron === SEARCH_CRON)
        .then((result) => console.log("Jobs discovery:", result))
        .catch((error) => {
          console.error("Jobs discovery failed:", error);
          throw error;
        })
    );
  },

  async fetch(request, env) {
    if (request.method !== "POST") {
      return new Response("Method not allowed", { status: 405 });
    }
    if (!env.CRON_SECRET ||
        request.headers.get("x-cron-secret") !== env.CRON_SECRET) {
      return new Response("Unauthorized", { status: 401 });
    }
    try {
      return Response.json({ success: true, ...await runDiscovery(env, false) });
    } catch (error) {
      console.error(error);
      return Response.json(
        { success: false, error: error.message },
        { status: 500 }
      );
    }
  },
};
