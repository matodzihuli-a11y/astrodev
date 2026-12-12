import { createClient } from 'npm:@supabase/supabase-js@2';

type StudentResult = {
  subject_id: string;
  percentage: number;
};

type ScoreBand = {
  subject_id: string | null;
  minimum_percentage: number;
  maximum_percentage: number;
  points: number;
};

type SubjectRule = {
  subject_id: string;
  treatment: 'include' | 'exclude' | 'required';
  priority: number;
  weight: number;
};

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  if (request.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  try {
    const authHeader = request.headers.get('Authorization');
    if (!authHeader) throw new Error('Missing authorization header');

    const supabaseUrl = Deno.env.get('SUPABASE_URL');
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!supabaseUrl || !anonKey || !serviceRoleKey) {
      throw new Error('Supabase environment configuration is incomplete');
    }

    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const { data: userData, error: userError } = await userClient.auth.getUser();
    if (userError || !userData.user) throw new Error('Unauthorized');

    const body = await request.json();
    const programmeId = body.programme_id as string | undefined;
    const academicYear = body.academic_year as number | undefined;
    const submittedResults = body.results as StudentResult[] | undefined;

    if (!programmeId || !academicYear) {
      throw new Error('programme_id and academic_year are required');
    }

    if (!Array.isArray(submittedResults) || submittedResults.length === 0) {
      throw new Error('results must contain at least one subject');
    }

    const results = submittedResults.map((result) => ({
      subject_id: result.subject_id,
      percentage: Number(result.percentage),
    }));

    if (results.some((result) =>
      !result.subject_id ||
      !Number.isFinite(result.percentage) ||
      result.percentage < 0 ||
      result.percentage > 100
    )) {
      throw new Error('Results contain an invalid subject or percentage');
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey);

    const { data: profile, error: profileError } = await adminClient
      .from('student_profiles')
      .select('id')
      .eq('user_id', userData.user.id)
      .maybeSingle();
    if (profileError) throw profileError;
    let studentProfile = profile;
    if (!studentProfile) {
      const { data: createdProfile, error: createProfileError } = await adminClient
        .from('student_profiles')
        .insert({ user_id: userData.user.id })
        .select('id')
        .single();
      if (createProfileError) throw createProfileError;
      studentProfile = createdProfile;
    }

    const { data: assignment, error: assignmentError } = await adminClient
      .from('programme_methodology_assignments')
      .select(`
        methodology_id,
        overrides,
        scoring_methodologies (
          id,
          version,
          status,
          selection_method,
          subjects_to_count,
          configuration
        )
      `)
      .eq('programme_id', programmeId)
      .eq('academic_year', academicYear)
      .maybeSingle();
    if (assignmentError) throw assignmentError;
    if (!assignment?.scoring_methodologies) {
      throw new Error('No methodology is assigned to this programme and academic year');
    }

    const methodology = Array.isArray(assignment.scoring_methodologies)
      ? assignment.scoring_methodologies[0]
      : assignment.scoring_methodologies;
    if (!methodology || methodology.status !== 'published') {
      throw new Error('The assigned methodology is not published');
    }

    const [bandsResponse, rulesResponse, requirementsResponse, programmeResponse] = await Promise.all([
      adminClient.from('aps_score_bands').select('*').eq('methodology_id', methodology.id),
      adminClient.from('methodology_subject_rules').select('*').eq('methodology_id', methodology.id),
      adminClient.from('programme_subject_requirements').select('*').eq('programme_id', programmeId),
      adminClient.from('programmes').select('minimum_aps').eq('id', programmeId).maybeSingle(),
    ]);

    if (bandsResponse.error) throw bandsResponse.error;
    if (rulesResponse.error) throw rulesResponse.error;
    if (requirementsResponse.error) throw requirementsResponse.error;
    if (programmeResponse.error) throw programmeResponse.error;

    const bands = (bandsResponse.data ?? []) as ScoreBand[];
    const rules = (rulesResponse.data ?? []) as SubjectRule[];
    const requirements = programmeResponse.data?.minimum_aps == null
      ? (requirementsResponse.data ?? [])
      : (requirementsResponse.data ?? []);

    const processed = results.map((result) => {
      const rule = rules.find((item) => item.subject_id === result.subject_id);
      if (rule?.treatment === 'exclude') {
        return {
          subject_id: result.subject_id,
          percentage: result.percentage,
          points: 0,
          included: false,
          exclusion_reason: 'Excluded by methodology',
        };
      }

      const subjectBands = bands.filter((band) =>
        band.subject_id === null || band.subject_id === result.subject_id
      );
      const subjectSpecificBands = subjectBands.filter((band) => band.subject_id === result.subject_id);
      const applicableBands = subjectSpecificBands.length > 0 ? subjectSpecificBands : subjectBands;
      const band = applicableBands.find((item) =>
        result.percentage >= item.minimum_percentage &&
        result.percentage < item.maximum_percentage
      ) ?? (applicableBands.find((item) =>
        item.maximum_percentage === 100 && result.percentage === 100
      ));

      if (!band) {
        throw new Error(`No scoring band found for subject ${result.subject_id}`);
      }

      return {
        subject_id: result.subject_id,
        percentage: result.percentage,
        points: Number((band.points * (rule?.weight ?? 1)).toFixed(2)),
        included: true,
      };
    });

    let included = processed.filter((item) => item.included);
    if (methodology.selection_method === 'best_n') {
      const subjectsToCount = methodology.subjects_to_count ?? 0;
      if (subjectsToCount <= 0) {
        throw new Error('best_n methodology requires subjects_to_count');
      }
      included = included
        .sort((a, b) => b.points - a.points)
        .slice(0, subjectsToCount);
    }

    const selectedIds = new Set(included.map((item) => item.subject_id));
    const breakdown = processed.map((item) => ({
      ...item,
      included: selectedIds.has(item.subject_id),
      exclusion_reason: selectedIds.has(item.subject_id)
        ? undefined
        : item.exclusion_reason ?? 'Not selected by methodology',
    }));

    const apsScore = included.reduce((total, item) => total + item.points, 0);

    const minimumApsPassed =
      programmeResponse.data?.minimum_aps == null ||
      apsScore >= Number(programmeResponse.data.minimum_aps);

    const subjectChecks = requirements.map((requirement) => {
      const result = results.find((item) => item.subject_id === requirement.subject_id);
      const passed = Boolean(
        result &&
        (requirement.minimum_percentage == null ||
          result.percentage >= Number(requirement.minimum_percentage))
      );
      return {
        subject_id: requirement.subject_id,
        minimum_percentage: requirement.minimum_percentage,
        requirement_type: requirement.requirement_type,
        passed,
      };
    });
    const eligibility = minimumApsPassed && subjectChecks.every((check) =>
      check.requirement_type === 'recommended' || check.passed
    );

    const inputSnapshot = {
      programme_id: programmeId,
      academic_year: academicYear,
      results,
      assignment_overrides: assignment.overrides,
    };
    const resultSnapshot = {
      methodology_id: methodology.id,
      methodology_version: methodology.version,
      aps_score: apsScore,
      eligible: eligibility,
      minimum_aps_passed: minimumApsPassed,
      subject_checks: subjectChecks,
      breakdown,
    };

    const { data: calculation, error: calculationError } = await adminClient
      .from('aps_calculations')
      .insert({
        student_id: studentProfile.id,
        programme_id: programmeId,
        methodology_id: methodology.id,
        methodology_version: methodology.version,
        academic_year: academicYear,
        aps_score: apsScore,
        eligible: eligibility,
        input_snapshot: inputSnapshot,
        result_snapshot: resultSnapshot,
      })
      .select('id')
      .single();
    if (calculationError) throw calculationError;

    const calculationItems = breakdown.map((item) => ({
      calculation_id: calculation.id,
      subject_id: item.subject_id,
      percentage: item.percentage,
      points: item.points,
      included: item.included,
      exclusion_reason: item.exclusion_reason ?? null,
    }));

    const { error: itemsError } = await adminClient
      .from('aps_calculation_items')
      .insert(calculationItems);
    if (itemsError) throw itemsError;

    return new Response(JSON.stringify({
      aps_score: apsScore,
      eligible: eligibility,
      minimum_aps_passed: minimumApsPassed,
      subject_checks: subjectChecks,
      breakdown,
      methodology: {
        id: methodology.id,
        version: methodology.version,
      },
      calculation_id: calculation.id,
    }), {
      status: 200,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Calculation failed';
    const status = message === 'Unauthorized' ? 401 : 400;
    return new Response(JSON.stringify({ error: message }), {
      status,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
