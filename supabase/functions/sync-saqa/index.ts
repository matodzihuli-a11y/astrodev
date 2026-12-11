import { createClient } from 'npm:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!supabaseUrl || !serviceRoleKey) {
    return new Response(JSON.stringify({ error: 'Supabase service configuration is missing.' }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const supabase = createClient(supabaseUrl, serviceRoleKey);
  const inferFieldOfStudy = (name: string) => {
    const text = name.toLocaleLowerCase();
    if (/engineering|engineer/.test(text)) return 'Engineering';
    if (/health|nursing|medicine|medical|pharmacy|therapy|clinical/.test(text)) return 'Health Sciences';
    if (/education|teaching|teacher/.test(text)) return 'Education';
    if (/information technology|computer science|computing|software|informatics|data science/.test(text)) return 'Information Technology';
    if (/law|legal/.test(text)) return 'Law';
    if (/accounting|finance|business|management|commerce|economics|marketing|human resource/.test(text)) return 'Business and Management';
    if (/agriculture|agricultural|horticulture|forestry/.test(text)) return 'Agriculture';
    if (/architecture|construction|building|town planning|quantity survey/.test(text)) return 'Architecture and Built Environment';
    if (/environment|conservation|nature|sustainability/.test(text)) return 'Environmental Studies';
    if (/hospitality|tourism|culinary|hotel/.test(text)) return 'Hospitality and Tourism';
    if (/social work|social science|psychology|human settlements|sociology/.test(text)) return 'Social Sciences';
    if (/art|design|music|film|media|communication|language|history|philosophy/.test(text)) return 'Arts and Humanities';
    if (/science|scientific|biology|chemistry|physics|mathematics|statistics|geology/.test(text)) return 'Science';
    return 'Other';
  };
  const run = await supabase
    .from('qualification_sync_runs')
    .insert({ source: 'SAQA', status: 'running' })
    .select('id')
    .single();
  if (run.error || !run.data) {
    return new Response(JSON.stringify({ error: run.error?.message ?? 'Could not start sync.' }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
  const runId = run.data.id;

  try {
    const base = 'https://regqs.saqa.org.za';
    const sessionResponse = await fetch(`${base}/search.php?cat=qual`);
    const setCookie = sessionResponse.headers.get('set-cookie');
    const cookie = setCookie?.split(';')[0] ?? '';
    const seenIds = new Set<string>();
    let offset = 0;
    let total = Number.POSITIVE_INFINITY;

    while (offset < total) {
      const form = new URLSearchParams({
        cat: 'qual',
        view: 'table',
        GO: 'Go',
        searchResultsATfirst: String(offset),
        QUALIFICATION_TITLE: '',
        QUALIFICATION_ID: '',
        NQF_LEVEL_ID: '',
        NQF_LEVEL_G2_ID: '',
        ABET_BAND_ID: '',
        SUBFIELD_ID: '',
        QUALIFICATION_TYPE_ID: '',
        NQF_SUBFRAMEWORK_ID: '',
        ORIGINATOR_ID: '',
        FIELD_ID: '',
        ETQA_ID: '',
        ACCRED_PROVIDER_ID: '',
        SEARCH_TEXT: '',
      });
      const response = await fetch(`${base}/search.php`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          Cookie: cookie,
        },
        body: form,
      });
      const html = await response.text();
      const resultMatch = html.match(/Result:\s*([\d]+)-([\d]+)\s+of\s+([\d]+)/i);
      if (resultMatch) total = Number(resultMatch[3]);

      const rows = html.matchAll(/<td valign=top>(\d+)<\/td>\s*<td valign=top>(.*?)<\/td>/gis);
      let pageCount = 0;
      for (const match of rows) {
        const saqaId = match[1];
        const name = match[2].replace(/<[^>]+>/g, '').replace(/&amp;/g, '&').trim();
        if (!saqaId || !name) continue;
        seenIds.add(saqaId);
        pageCount += 1;
        await supabase.from('qualifications').upsert({
          saqa_id: saqaId,
          name,
          field_of_study: inferFieldOfStudy(name),
          saqa_url: `${base}/showQualification.php?id=${saqaId}`,
          saqa_status: 'registered',
          is_active: true,
          last_synced_at: new Date().toISOString(),
          updated_at: new Date().toISOString(),
        }, { onConflict: 'saqa_id' });
      }

      if (!pageCount) break;
      offset += 20;
    }

    const seen = [...seenIds];
    const activeRows = await supabase
      .from('qualifications')
      .select('id,saqa_id')
      .eq('is_active', true)
      .not('saqa_id', 'like', 'legacy-%');
    if (activeRows.error) throw new Error(activeRows.error.message);
    const staleData = (activeRows.data ?? []).filter((row) => row.saqa_id && !seenIds.has(row.saqa_id));
    if (staleData.length) {
      await supabase
        .from('qualifications')
        .update({ is_active: false, saqa_status: 'inactive', updated_at: new Date().toISOString() })
        .in('id', staleData.map((row) => row.id));
    }

    await supabase
      .from('qualification_sync_runs')
      .update({
        status: 'succeeded',
        completed_at: new Date().toISOString(),
        qualifications_seen: seen.length,
        qualifications_added: seen.length,
        qualifications_removed: staleData.length,
      })
      .eq('id', runId);

    return new Response(JSON.stringify({
      status: 'succeeded',
      qualifications_seen: seen.length,
      qualifications_removed: staleData.length,
    }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Unknown sync error';
    await supabase
      .from('qualification_sync_runs')
      .update({ status: 'failed', completed_at: new Date().toISOString(), error_message: message })
      .eq('id', runId);
    return new Response(JSON.stringify({ error: message }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
