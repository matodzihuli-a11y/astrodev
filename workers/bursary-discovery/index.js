
const SEARCH_CRON = "0 4 * * *";
const MAX_SEARCH_RESULTS = 5;
const MAX_JOBS_PER_CHECK = 1;
const MAX_ATTEMPTS = 5;

const SUPABASE_HEADERS = (env) => ({
  apikey: env.SUPABASE_SERVICE_ROLE_KEY,
  Authorization: `Bearer ${env.SUPABASE_SERVICE_ROLE_KEY}`,
});

function validateEnvironment(env) {
  const required = [
    "PARALLEL_API_KEY",
    "SUPABASE_URL",
    "SUPABASE_SERVICE_ROLE_KEY",
  ];

  for (const name of required) {
    if (!env[name]) {
      throw new Error(`Missing environment variable: ${name}`);
    }
  }
}

async function supabaseRequest(env, path, options = {}) {
  const response = await fetch(
    `${env.SUPABASE_URL}/rest/v1/${path}`,
    {
      ...options,
      headers: {
        ...SUPABASE_HEADERS(env),
        "Content-Type": "application/json",
        ...options.headers,
      },
    }
  );

  return response;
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

// --------------------------------------------------
// 1. SEARCH FOR SOUTH AFRICAN BURSARY PAGES
// --------------------------------------------------

async function searchBursaryPages(env) {
  const searches = [
    "South Africa bursaries currently open",
    "South Africa undergraduate bursaries",
    "South Africa postgraduate bursaries",
    "South Africa engineering bursaries",
    "South Africa medical and nursing bursaries",
    "South Africa university bursaries",
    "South Africa government bursaries",
    "South Africa private company bursaries",
  ];

  const response = await parallelRequest(env, "/v1/search", {
    method: "POST",
    body: JSON.stringify({
  objective:
    "Find genuine South African bursary and scholarship " +
    "web pages that may contain one or more individual " +
    "funding opportunities. Prioritise official university, " +
    "government and organisation websites.",

  search_queries: searches,

  mode: "fast",

  advanced_settings: {
    max_results: MAX_SEARCH_RESULTS,
  },
}),
  });

  if (!response.ok) {
    throw new Error(
      `Parallel Search error ${response.status}: ` +
      await response.text()
    );
  }

  const data = await response.json();
  return (data.results || []).slice(0, MAX_SEARCH_RESULTS);
}

// --------------------------------------------------
// 2. CREATE A TASK THAT EXTRACTS MULTIPLE BURSARIES
// --------------------------------------------------

async function createExtractionTask(env, page) {
  const sourceUrl = page.url;

  const taskInput = {
    source_url: sourceUrl,
    page_title: page.title || "",
    search_excerpt: Array.isArray(page.excerpts)
      ? page.excerpts
          .map((item) =>
            typeof item === "string" ? item : item.text || ""
          )
          .join("\n")
      : typeof page.excerpts === "string"
        ? page.excerpts
        : page.snippet || "",
  };

  const outputSchema = {
    type: "json",
    json_schema: {
      type: "object",
      properties: {
        bursaries: {
          type: "array",
          description:
            "Every distinct bursary or scholarship opportunity " +
            "found on the supplied source page. Return one object " +
            "per opportunity, not one object for the entire page.",
          items: {
            type: "object",
            properties: {
              title: {
                type: "string",
                description: "The specific bursary opportunity name.",
              },
              provider: {
                type: ["string", "null"],
                description: "The organisation funding the bursary.",
              },
              description: {
                type: ["string", "null"],
              },
              eligibility_criteria: {
                type: ["string", "null"],
              },
              application_url: {
                type: ["string", "null"],
              },
              field_of_study: {
                type: "array",
                items: { type: "string" },
              },
              qualification_levels: {
                type: "array",
                items: { type: "string" },
              },
              institutions: {
                type: "array",
                items: { type: "string" },
              },
              provinces: {
                type: "array",
                items: { type: "string" },
              },
              funding_type: {
                type: ["string", "null"],
              },
              amount_min: {
                type: ["number", "null"],
              },
              amount_max: {
                type: ["number", "null"],
              },
              closing_date: {
                type: ["string", "null"],
                description:
                  "Closing date exactly as stated, for example " +
                  "2027-01-15, 15 January, or January.",
              },
            },
            required: [
              "title",
              "provider",
              "description",
              "eligibility_criteria",
              "application_url",
              "field_of_study",
              "qualification_levels",
              "institutions",
              "provinces",
              "funding_type",
              "amount_min",
              "amount_max",
              "closing_date",
            ],
            additionalProperties: false,
          },
        },
      },
      required: ["bursaries"],
      additionalProperties: false,
    },
  };

  const prompt =
    "Research the supplied South African bursary source page. " +
    "Identify and extract EVERY distinct bursary or scholarship " +
    "opportunity described on the page. A page listing five " +
    "bursaries must produce five separate objects in the bursaries " +
    "array. Do not combine different opportunities. " +
    "Use the supplied source URL as the source page for every " +
    "opportunity. Extract the actual provider, title, eligibility, " +
    "application URL, funding details and closing date where " +
    "available. Do not invent or guess missing information. " +
    "Preserve the stated closing date, even when it contains " +
    "only a day and month or only a month. " +
    "Do not include any opportunity whose closing date has already " +
    "passed. Include opportunities closing today or later, and " +
    "opportunities with no stated closing date. " +
    "Use null for unavailable individual values and empty arrays " +
    "when no applicable list is provided. Only include genuine " +
    "bursary or scholarship opportunities, not general articles, " +
    "news stories or unrelated funding information. " +
    "Return the structured JSON requested.";

  const response = await parallelRequest(env, "/v1/tasks/runs", {
    method: "POST",
    body: JSON.stringify({
      input: {
        instructions: prompt,
        ...taskInput,
      },
      processor: "core",
      task_spec: {
        output_schema: outputSchema,
      },
    }),
  });

  if (!response.ok) {
    throw new Error(
      `Parallel Task creation error ${response.status}: ` +
      await response.text()
    );
  }

  return response.json();
}

// --------------------------------------------------
// 3. SAVE TASK RUNS IN SUPABASE
// --------------------------------------------------

async function queueBursaryPages(env) {
  const pages = await searchBursaryPages(env);

  let queued = 0;
  let skipped = 0;

  const today = new Date().toISOString().slice(0, 10);
  const seenUrls = new Set();

  for (const page of pages) {
    if (!page.url || !page.title) {
      skipped++;
      continue;
    }

    let sourceUrl;

    try {
      const parsed = new URL(page.url);

      if (!["http:", "https:"].includes(parsed.protocol)) {
        skipped++;
        continue;
      }

      sourceUrl = parsed.href;
    } catch {
      skipped++;
      continue;
    }

    const normalisedUrl = sourceUrl.toLowerCase();

    if (seenUrls.has(normalisedUrl)) {
      skipped++;
      continue;
    }

    seenUrls.add(normalisedUrl);

    // Avoid creating the same page task twice on the same day.
    const existingResponse = await supabaseRequest(
      env,
      "bursary_discovery_jobs?select=id" +
        `&source_url=eq.${encodeURIComponent(sourceUrl)}` +
        `&discovery_date=eq.${today}&limit=1`
    );

    if (!existingResponse.ok) {
  const errorDetails = await existingResponse.text();

  throw new Error(
    `Supabase discovery jobs query failed. ` +
    `HTTP ${existingResponse.status}: ${errorDetails}`
  );
}

    const existing = await existingResponse.json();

    if (existing.length > 0) {
      skipped++;
      continue;
    }

    const task = await createExtractionTask(env, {
      ...page,
      url: sourceUrl,
    });

    if (!task.run_id) {
      throw new Error("Parallel did not return a Task run ID.");
    }

    const saveResponse = await supabaseRequest(
      env,
      "bursary_discovery_jobs",
      {
        method: "POST",
        headers: { Prefer: "return=minimal" },
        body: JSON.stringify({
          run_id: task.run_id,
          source_url: sourceUrl,
          page_title: page.title,
          discovery_date: today,
          status: "queued",
        }),
      }
    );

    if (!saveResponse.ok) {
      throw new Error(
        "Could not save Task run: " +
        await saveResponse.text()
      );
    }

    queued++;
  }

  return {
    pages_found: pages.length,
    tasks_queued: queued,
    skipped,
  };
}

// --------------------------------------------------
// 4. CHECK WHETHER A BURSARY ALREADY EXISTS
// --------------------------------------------------

async function getExistingBursaryTitles(env, sourceUrl) {
  const url = new URL(
    `${env.SUPABASE_URL}/rest/v1/bursaries`
  );

  url.searchParams.set("select", "id,title");
  url.searchParams.set("source_url", `eq.${sourceUrl}`);
  url.searchParams.set("limit", "100");

  const response = await fetch(url, {
    headers: SUPABASE_HEADERS(env),
  });

  if (!response.ok) {
    throw new Error("Could not check existing bursaries.");
  }

  const existing = await response.json();
  return new Set(
    existing
      .map((item) => item.title?.trim().toLowerCase())
      .filter(Boolean)
  );
}

// --------------------------------------------------
// 5. VALIDATE AND INSERT EACH INDIVIDUAL BURSARY
// --------------------------------------------------

function validHttpUrl(value) {
  if (!value || typeof value !== "string") return null;

  try {
    const url = new URL(value);

    if (!["http:", "https:"].includes(url.protocol)) {
      return null;
    }

    return url.href;
  } catch {
    return null;
  }
}

function validIsoDate(year, month, day) {
  const date = new Date(Date.UTC(year, month - 1, day));
  const value =
    `${year.toString().padStart(4, "0")}-` +
    `${month.toString().padStart(2, "0")}-` +
    `${day.toString().padStart(2, "0")}`;

  return !Number.isNaN(date.getTime()) &&
    date.toISOString().slice(0, 10) === value
      ? value
      : null;
}

function validDate(value) {
  if (typeof value !== "string") {
    return null;
  }

  const text = value.trim().replace(/(\d)(st|nd|rd|th)\b/gi, "$1");
  const currentYear = new Date().getUTCFullYear();
  const isoMatch = text.match(/^(\d{4})-(\d{2})-(\d{2})$/);
  if (isoMatch) {
    return validIsoDate(
      Number(isoMatch[1]),
      Number(isoMatch[2]),
      Number(isoMatch[3])
    );
  }

  const monthNames = [
    "january", "february", "march", "april", "may", "june",
    "july", "august", "september", "october", "november", "december",
  ];
  const monthNumbers = new Map(
    monthNames.flatMap((name, index) => [
      [name, index + 1],
      [name.slice(0, 3), index + 1],
    ])
  );
  const monthToken = text
    .toLowerCase()
    .replace(/[,.]/g, "")
    .split(/\s+/);
  const monthIndex = monthToken.findIndex((part) =>
    monthNumbers.has(part)
  );

  if (monthIndex === -1) {
    const shortNumericDate = text.match(/^(\d{1,2})[/-](\d{1,2})$/);
    return shortNumericDate
      ? validIsoDate(
          currentYear,
          Number(shortNumericDate[2]),
          Number(shortNumericDate[1])
        )
      : null;
  }

  const month = monthNumbers.get(monthToken[monthIndex]);
  const yearToken = monthToken.find((part) => /^\d{4}$/.test(part));
  const year = yearToken ? Number(yearToken) : currentYear;
  const dayToken = monthToken.find((part) =>
    /^\d{1,2}$/.test(part)
  );

  if (dayToken) {
    return validIsoDate(year, month, Number(dayToken));
  }

  const lastDay = new Date(Date.UTC(year, month, 0)).getUTCDate();
  return validIsoDate(year, month, lastDay);
}

function hasClosingDatePassed(value) {
  if (!value) return false;

  const today = new Date().toISOString().slice(0, 10);
  return value < today;
}

function validAmount(value) {
  return typeof value === "number" &&
    Number.isFinite(value) &&
    value >= 0
      ? value
      : null;
}

function cleanArray(value) {
  if (!Array.isArray(value)) return [];

  return [...new Set(
    value
      .filter((item) => typeof item === "string")
      .map((item) => item.trim())
      .filter(Boolean)
  )];
}

async function insertExtractedBursaries(env, sourceUrl, items) {
  const existingTitles = await getExistingBursaryTitles(env, sourceUrl);
  const rows = [];
  let duplicates = 0;

  for (const item of items) {
    if (!item || typeof item.title !== "string" ||
        !item.title.trim()) {
      continue;
    }

    const title = item.title.trim();
    const normalisedTitle = title.toLowerCase();
    const closingDate = validDate(item.closing_date);

    if (hasClosingDatePassed(closingDate)) {
      continue;
    }

    if (existingTitles.has(normalisedTitle)) {
      duplicates++;
      continue;
    }

    existingTitles.add(normalisedTitle);

    const amountMin = validAmount(item.amount_min);
    const amountMax = validAmount(item.amount_max);
    const safeAmountMax =
      amountMin !== null &&
      amountMax !== null &&
      amountMax < amountMin
        ? null
        : amountMax;

    rows.push({
      title,
      provider:
        typeof item.provider === "string" && item.provider.trim()
          ? item.provider.trim()
          : "To be verified",
      description:
        typeof item.description === "string"
          ? item.description.slice(0, 10000)
          : null,
      eligibility_criteria:
        typeof item.eligibility_criteria === "string"
          ? item.eligibility_criteria.slice(0, 10000)
          : null,
      application_url: validHttpUrl(item.application_url),
      source_url: sourceUrl,
      source_domain: new URL(sourceUrl).hostname,
      discovery_method: "parallel",
      review_status: "pending",
      is_active: true,
      field_of_study: cleanArray(item.field_of_study),
      qualification_levels: cleanArray(item.qualification_levels),
      institutions: cleanArray(item.institutions),
      provinces: cleanArray(item.provinces),
      funding_type:
        typeof item.funding_type === "string"
          ? item.funding_type
          : null,
      amount_min: amountMin,
      amount_max: safeAmountMax,
      currency: "ZAR",
      closing_date: closingDate,
      discovered_at: new Date().toISOString(),
    });
  }

  if (rows.length === 0) {
    return { inserted: 0, duplicates };
  }

  const response = await supabaseRequest(
    env,
    "bursaries",
    {
      method: "POST",
      headers: { Prefer: "return=minimal" },
      body: JSON.stringify(rows),
    }
  );

  if (response.status === 409) {
    return { inserted: 0, duplicates: duplicates + rows.length };
  }

  if (!response.ok) {
    throw new Error(
      `Bursary insert failed: ${await response.text()}`
    );
  }

  return { inserted: rows.length, duplicates };
}

// --------------------------------------------------
// 6. PROCESS COMPLETED TASK RUNS
// --------------------------------------------------

async function processPendingTasks(env) {
  const jobsResponse = await supabaseRequest(
    env,
    "bursary_discovery_jobs?select=*&status=eq.queued" +
      "&order=created_at.asc" +
      `&attempts=lt.${MAX_ATTEMPTS}` +
      `&limit=${MAX_JOBS_PER_CHECK}`
  );

  if (!jobsResponse.ok) {
    throw new Error("Could not retrieve queued Task runs.");
  }

  const jobs = await jobsResponse.json();

  let completed = 0;
  let inserted = 0;
  let duplicates = 0;
  let failed = 0;

  for (const job of jobs) {
    try {
      const statusResponse = await parallelRequest(
        env,
        `/v1/tasks/runs/${encodeURIComponent(job.run_id)}`
      );

      if (!statusResponse.ok) {
        throw new Error(
          `Could not retrieve Task status: ${statusResponse.status}`
        );
      }

      const taskStatus = await statusResponse.json();

      if (taskStatus.status === "failed" ||
          taskStatus.status === "cancelled") {
        throw new Error(
          `Parallel Task ended with status: ${taskStatus.status}`
        );
      }

      if (taskStatus.status !== "completed") {
        continue;
      }

      const resultResponse = await parallelRequest(
        env,
        `/v1/tasks/runs/${encodeURIComponent(job.run_id)}/result`
      );

      if (!resultResponse.ok) {
        throw new Error(
          `Could not retrieve Task result: ${resultResponse.status}`
        );
      }

      const result = await resultResponse.json();
      const content = result.output?.content;

      const extracted =
        typeof content === "string"
          ? JSON.parse(content)
          : content;

      const bursaries = extracted?.bursaries;

      if (!Array.isArray(bursaries)) {
        throw new Error(
          "Task result did not contain a bursaries array."
        );
      }

      const insertResult = await insertExtractedBursaries(
        env,
        job.source_url,
        bursaries
      );

      inserted += insertResult.inserted;
      duplicates += insertResult.duplicates;

      const updateResponse = await supabaseRequest(
        env,
        `bursary_discovery_jobs?id=eq.${job.id}`,
        {
          method: "PATCH",
          body: JSON.stringify({
            status: "completed",
            result_count: bursaries.length,
            completed_at: new Date().toISOString(),
            last_error: null,
          }),
        }
      );

      if (!updateResponse.ok) {
        throw new Error("Could not mark Task job as completed.");
      }

      completed++;

    } catch (error) {
      console.error("Task processing failed:", job.run_id, error);

      const attempts = (job.attempts || 0) + 1;

      const updateResponse = await supabaseRequest(
        env,
        `bursary_discovery_jobs?id=eq.${job.id}`,
        {
          method: "PATCH",
          body: JSON.stringify({
            attempts,
            status: attempts >= MAX_ATTEMPTS ? "failed" : "queued",
            last_error: String(error.message).slice(0, 1000),
          }),
        }
      );

      if (!updateResponse.ok) {
        console.error("Could not update failed Task job.");
      }

      failed++;
    }
  }

  return {
    jobs_checked: jobs.length,
    tasks_completed: completed,
    bursaries_inserted: inserted,
    duplicates,
    failed,
  };
}

// --------------------------------------------------
// 7. MAIN WORKER
// --------------------------------------------------

async function runDiscovery(env, runSearch = false) {
  validateEnvironment(env);

  // Search only. Do not process extraction tasks here.
  if (runSearch) {
    const searchResult = await queueBursaryPages(env);

    return {
      search: searchResult,
      processing: null,
    };
  }

  // Process queued extraction tasks only.
  const processingResult = await processPendingTasks(env);

  return {
    search: null,
    processing: processingResult,
  };
}

export default {
  async scheduled(controller, env, ctx) {
    const runSearch = controller.cron === SEARCH_CRON;

    ctx.waitUntil(
      runDiscovery(env, runSearch)
        .then((result) => {
          console.log("Bursary discovery:", result);
        })
        .catch((error) => {
          console.error("Bursary discovery failed:", error);
          throw error;
        })
    );
  },

  async fetch(request, env) {
    if (request.method !== "POST") {
      return new Response("Method not allowed", { status: 405 });
    }

    if (
      !env.CRON_SECRET ||
      request.headers.get("x-cron-secret") !== env.CRON_SECRET
    ) {
      return new Response("Unauthorized", { status: 401 });
    }

    try {
      const result = await runDiscovery(env, false);

      return Response.json({
        success: true,
        ...result,
      });
    } catch (error) {
      console.error(error);

      return Response.json(
        {
          success: false,
          error: error.message,
        },
        { status: 500 }
      );
    }
  },
};
