const SEARCH_CRON = "0 5 * * *";
const MAX_SEARCH_RESULTS = 3;
const MAX_INSTITUTIONS_PER_SEARCH = 20;
const MAX_JOBS_PER_CHECK = 1;
const MAX_ATTEMPTS = 5;

const supabaseHeaders = (env) => ({
  apikey: env.SUPABASE_SERVICE_ROLE_KEY,
  Authorization: `Bearer ${env.SUPABASE_SERVICE_ROLE_KEY}`,
});

function validateEnvironment(env) {
  for (const name of ["PARALLEL_API_KEY", "SUPABASE_URL", "SUPABASE_SERVICE_ROLE_KEY"]) {
    if (!env[name]) throw new Error(`Missing environment variable: ${name}`);
  }
}

async function supabaseRequest(env, path, options = {}) {
  return fetch(`${env.SUPABASE_URL}/rest/v1/${path}`, {
    ...options,
    headers: {
      ...supabaseHeaders(env),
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

function validHttpUrl(value) {
  if (typeof value !== "string" || !value.trim()) return null;
  try {
    const url = new URL(value.trim());
    return ["http:", "https:"].includes(url.protocol) ? url.href : null;
  } catch {
    return null;
  }
}

function validDate(value) {
  if (typeof value !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return null;
  const date = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(date.getTime()) && date.toISOString().slice(0, 10) === value
    ? value
    : null;
}

async function getInstitutions(env) {
  const response = await supabaseRequest(
    env,
    "institutions?select=id,name,website,institution_type,status" +
      "&status=eq.active" +
      "&institution_type=in.(university,tvet_college)" +
      "&order=name.asc&limit=300"
  );
  if (!response.ok) throw new Error(`Could not retrieve institutions: ${await response.text()}`);
  return response.json();
}

async function createInstitutionTask(env, institution, page) {
  const sourceUrl = validHttpUrl(page.url);
  if (!sourceUrl) throw new Error("Invalid search result URL.");

  const outputSchema = {
    type: "json",
    json_schema: {
      type: "object",
      properties: {
        application_dates: {
          type: "array",
          items: {
            type: "object",
            properties: {
              name: { type: ["string", "null"] },
              academic_year: { type: ["integer", "null"] },
              opens: { type: ["string", "null"] },
              closes: { type: ["string", "null"] },
              status: { type: ["string", "null"] },
              source_url: { type: ["string", "null"] },
            },
            required: ["name", "academic_year", "opens", "closes", "status", "source_url"],
            additionalProperties: false,
          },
        },
      },
      required: ["application_dates"],
      additionalProperties: false,
    },
  };

  const prompt =
    `Research the official application information for ${institution.name}, ` +
    "a South African university or TVET college. Identify distinct application " +
    "opening and closing dates for undergraduate or college applications. " +
    "Use the supplied page only as supporting evidence. Do not invent dates, " +
    "do not infer dates from previous years, and do not report a date unless " +
    "it is explicitly published for the named institution and academic year. " +
    "Use null for unavailable values. Return ISO YYYY-MM-DD dates and status " +
    "as open, closed or unknown.";

  const response = await parallelRequest(env, "/v1/tasks/runs", {
    method: "POST",
    body: JSON.stringify({
      input: {
        instructions: prompt,
        institution_name: institution.name,
        institution_website: institution.website || null,
        source_url: sourceUrl,
        page_title: page.title || "",
        search_excerpt: Array.isArray(page.excerpts)
          ? page.excerpts.map((item) => typeof item === "string" ? item : item.text || "").join("\n")
          : typeof page.excerpts === "string" ? page.excerpts : page.snippet || "",
      },
      processor: "core",
      task_spec: { output_schema: outputSchema },
    }),
  });

  if (!response.ok) {
    throw new Error(`Parallel Task creation error ${response.status}: ${await response.text()}`);
  }
  return response.json();
}

async function queueInstitutionPages(env) {
  const institutions = await getInstitutions(env);
  const today = new Date().toISOString().slice(0, 10);
  let queued = 0;
  let skipped = 0;

  for (const institution of institutions.slice(0, MAX_INSTITUTIONS_PER_SEARCH)) {
    const searchResponse = await parallelRequest(env, "/v1/search", {
      method: "POST",
      body: JSON.stringify({
        objective:
          `Find official application opening and closing date pages for ${institution.name} ` +
          "in South Africa. Prioritise the institution's own admissions website.",
        search_queries: [
          `${institution.name} official applications open closing date`,
          `${institution.name} undergraduate application dates`,
          `${institution.name} admissions applications 2027`,
        ],
        mode: "fast",
        advanced_settings: { max_results: MAX_SEARCH_RESULTS },
      }),
    });

    if (!searchResponse.ok) {
      skipped++;
      continue;
    }

    const searchData = await searchResponse.json();
    for (const page of (searchData.results || []).slice(0, MAX_SEARCH_RESULTS)) {
      const sourceUrl = validHttpUrl(page.url);
      if (!sourceUrl) {
        skipped++;
        continue;
      }

      const existingResponse = await supabaseRequest(
        env,
        "application_date_discovery_jobs?select=id" +
          `&institution_id=eq.${institution.id}` +
          `&source_url=eq.${encodeURIComponent(sourceUrl)}` +
          `&discovery_date=eq.${today}&limit=1`
      );
      if (!existingResponse.ok) {
        throw new Error(`Could not check application date job: ${await existingResponse.text()}`);
      }
      if ((await existingResponse.json()).length > 0) {
        skipped++;
        continue;
      }

      const task = await createInstitutionTask(env, institution, { ...page, url: sourceUrl });
      if (!task.run_id) throw new Error("Parallel did not return a Task run ID.");

      const saveResponse = await supabaseRequest(env, "application_date_discovery_jobs", {
        method: "POST",
        headers: { Prefer: "return=minimal" },
        body: JSON.stringify({
          institution_id: institution.id,
          institution_name: institution.name,
          source_url: sourceUrl,
          page_title: page.title || null,
          run_id: task.run_id,
          discovery_date: today,
          status: "queued",
        }),
      });
      if (!saveResponse.ok) {
        throw new Error(`Could not save application date Task run: ${await saveResponse.text()}`);
      }
      queued++;
    }
  }

  return { institutions_checked: institutions.slice(0, MAX_INSTITUTIONS_PER_SEARCH).length, queued, skipped };
}

async function processPendingTasks(env) {
  const jobsResponse = await supabaseRequest(
    env,
    "application_date_discovery_jobs?select=*&status=eq.queued" +
      `&order=created_at.asc&attempts=lt.${MAX_ATTEMPTS}&limit=${MAX_JOBS_PER_CHECK}`
  );
  if (!jobsResponse.ok) throw new Error(`Could not retrieve queued jobs: ${await jobsResponse.text()}`);
  const jobs = await jobsResponse.json();

  let completed = 0;
  let inserted = 0;
  let failed = 0;

  for (const job of jobs) {
    try {
      const statusResponse = await parallelRequest(
        env,
        `/v1/tasks/runs/${encodeURIComponent(job.run_id)}`
      );
      if (!statusResponse.ok) throw new Error(`Could not retrieve Task status: ${statusResponse.status}`);
      const taskStatus = await statusResponse.json();
      if (taskStatus.status === "failed" || taskStatus.status === "cancelled") {
        throw new Error(`Parallel Task ended with status: ${taskStatus.status}`);
      }
      if (taskStatus.status !== "completed") continue;

      const resultResponse = await parallelRequest(
        env,
        `/v1/tasks/runs/${encodeURIComponent(job.run_id)}/result`
      );
      if (!resultResponse.ok) throw new Error(`Could not retrieve Task result: ${resultResponse.status}`);
      const result = await resultResponse.json();
      const content = result.output?.content;
      const extracted = typeof content === "string" ? JSON.parse(content) : content;
      const items = extracted?.application_dates;
      if (!Array.isArray(items)) throw new Error("Task result did not contain an application_dates array.");

      const rows = [];
      for (const item of items) {
        if (!item || typeof item !== "object") continue;
        const closes = validDate(item.closes);
        const opens = validDate(item.opens);
        const name = typeof item.name === "string" ? item.name.trim() : "";
        if (!name || (!opens && !closes)) continue;

        const status = ["open", "closed", "unknown"].includes(item.status) ? item.status : "unknown";
        const academicYear = Number.isInteger(item.academic_year) ? item.academic_year : null;
        const sourceUrl = validHttpUrl(item.source_url) || job.source_url;
        rows.push({
          institution_id: job.institution_id,
          name,
          academic_year: academicYear,
          opens,
          closes,
          status,
          source_url: sourceUrl,
          last_verified: new Date().toISOString().slice(0, 10),
          is_active: true,
          review_status: "pending",
          discovery_method: "parallel",
          source_domain: new URL(sourceUrl).hostname,
          discovered_at: new Date().toISOString(),
        });
      }

      if (rows.length > 0) {
        const insertResponse = await supabaseRequest(env, "application_dates", {
          method: "POST",
          headers: { Prefer: "return=minimal" },
          body: JSON.stringify(rows),
        });
        if (!insertResponse.ok) {
          throw new Error(`Application date insert failed: ${await insertResponse.text()}`);
        }
        inserted += rows.length;
      }

      const updateResponse = await supabaseRequest(
        env,
        `application_date_discovery_jobs?id=eq.${job.id}`,
        {
          method: "PATCH",
          body: JSON.stringify({
            status: "completed",
            result_count: rows.length,
            completed_at: new Date().toISOString(),
            last_error: null,
          }),
        }
      );
      if (!updateResponse.ok) throw new Error("Could not mark application date job completed.");
      completed++;
    } catch (error) {
      const attempts = (job.attempts || 0) + 1;
      await supabaseRequest(env, `application_date_discovery_jobs?id=eq.${job.id}`, {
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

  return { jobs_checked: jobs.length, tasks_completed: completed, application_dates_inserted: inserted, failed };
}

async function runDiscovery(env, runSearch = false) {
  validateEnvironment(env);
  return runSearch
    ? { search: await queueInstitutionPages(env), processing: null }
    : { search: null, processing: await processPendingTasks(env) };
}

export default {
  async scheduled(controller, env, ctx) {
    const runSearch = controller.cron === SEARCH_CRON;
    ctx.waitUntil(
      runDiscovery(env, runSearch)
        .then((result) => console.log("Application date discovery:", result))
        .catch((error) => {
          console.error("Application date discovery failed:", error);
          throw error;
        })
    );
  },

  async fetch(request, env) {
    if (request.method !== "POST") return new Response("Method not allowed", { status: 405 });
    if (!env.CRON_SECRET || request.headers.get("x-cron-secret") !== env.CRON_SECRET) {
      return new Response("Unauthorized", { status: 401 });
    }
    try {
      const body = await request.json().catch(() => ({}));
      const result = await runDiscovery(env, body.action === "search");
      return Response.json({ success: true, ...result });
    } catch (error) {
      return Response.json({ success: false, error: error.message }, { status: 500 });
    }
  },
};
