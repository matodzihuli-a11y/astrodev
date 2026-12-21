export const ASSESSMENT_VERSION = '1.0';

export type Dimension =
	| 'realistic'
	| 'investigative'
	| 'artistic'
	| 'social'
	| 'enterprising'
	| 'conventional';

export type AssessmentOption = {
	label: string;
	value: number;
};

export type AssessmentQuestion = {
	id: string;
	module: 'Interests' | 'Activities' | 'Values' | 'Work style' | 'Skills' | 'Readiness';
	prompt: string;
	dimension: Dimension;
};

export type CareerCandidate = {
	id: string;
	title: string;
	slug: string;
	short_description: string | null;
	category_id: string | null;
	career_categories?: {
		name?: string | null;
		slug?: string | null;
	} | null;
};

export type CareerMatch = CareerCandidate & {
	matchScore: number;
	reasons: string[];
};

export const DIMENSION_LABELS: Record<Dimension, string> = {
	realistic: 'Practical and technical',
	investigative: 'Analytical and curious',
	artistic: 'Creative and expressive',
	social: 'People and service',
	enterprising: 'Leading and influencing',
	conventional: 'Organised and detail-focused',
};

export const scaleOptions: AssessmentOption[] = [
	{ label: 'Not like me', value: 1 },
	{ label: 'A little like me', value: 2 },
	{ label: 'Somewhat like me', value: 3 },
	{ label: 'Mostly like me', value: 4 },
	{ label: 'Very much like me', value: 5 },
];

export const questions: AssessmentQuestion[] = [
	{ id: 'i1', module: 'Interests', prompt: 'I enjoy working with tools, equipment, plants, animals or physical systems.', dimension: 'realistic' },
	{ id: 'i2', module: 'Interests', prompt: 'I like investigating why something happens and finding evidence for an answer.', dimension: 'investigative' },
	{ id: 'i3', module: 'Interests', prompt: 'I enjoy making, designing, writing or presenting something original.', dimension: 'artistic' },
	{ id: 'i4', module: 'Interests', prompt: 'I feel motivated when I can teach, care for or support other people.', dimension: 'social' },
	{ id: 'i5', module: 'Activities', prompt: 'I enjoy leading a project, persuading others or spotting an opportunity.', dimension: 'enterprising' },
	{ id: 'i6', module: 'Activities', prompt: 'I like bringing order to information, schedules, records or processes.', dimension: 'conventional' },
	{ id: 'a1', module: 'Activities', prompt: 'I would enjoy building, repairing, testing or operating something.', dimension: 'realistic' },
	{ id: 'a2', module: 'Activities', prompt: 'I would enjoy analysing data, patterns, experiments or complex problems.', dimension: 'investigative' },
	{ id: 'a3', module: 'Values', prompt: 'I would enjoy communicating an idea through visuals, performance or stories.', dimension: 'artistic' },
	{ id: 'a4', module: 'Values', prompt: 'I would enjoy helping someone work through a practical or personal challenge.', dimension: 'social' },
	{ id: 'a5', module: 'Values', prompt: 'I would enjoy organising people and taking responsibility for an outcome.', dimension: 'enterprising' },
	{ id: 'a6', module: 'Values', prompt: 'I would enjoy checking details and making sure work follows the right standard.', dimension: 'conventional' },
	{ id: 'v1', module: 'Work style', prompt: 'Work that produces something tangible or visibly improves a system is important to me.', dimension: 'realistic' },
	{ id: 'v2', module: 'Work style', prompt: 'Having time to think deeply and understand a problem is important to me.', dimension: 'investigative' },
	{ id: 'v3', module: 'Work style', prompt: 'Personal expression and room for new ideas are important to me.', dimension: 'artistic' },
	{ id: 'v4', module: 'Work style', prompt: 'Making a positive difference to people or a community is important to me.', dimension: 'social' },
	{ id: 'v5', module: 'Skills', prompt: 'Earning more responsibility, influence or business ownership appeals to me.', dimension: 'enterprising' },
	{ id: 'v6', module: 'Skills', prompt: 'Clear expectations, stability and reliable procedures are important to me.', dimension: 'conventional' },
	{ id: 'w1', module: 'Skills', prompt: 'I prefer practical, hands-on work over spending most of the day with paperwork.', dimension: 'realistic' },
	{ id: 'w2', module: 'Skills', prompt: 'I am comfortable working independently until I have solved a difficult question.', dimension: 'investigative' },
	{ id: 'w3', module: 'Readiness', prompt: 'I am comfortable beginning with an unclear brief and developing a new approach.', dimension: 'artistic' },
	{ id: 'w4', module: 'Readiness', prompt: 'I communicate well with people who have different needs or experiences.', dimension: 'social' },
	{ id: 's1', module: 'Readiness', prompt: 'I can organise a team or explain a plan clearly when a deadline matters.', dimension: 'enterprising' },
	{ id: 'r1', module: 'Readiness', prompt: 'I consistently notice errors, missing information or steps that need to be checked.', dimension: 'conventional' },
];

const categoryDimensions: Record<string, Dimension[]> = {
	'accounting-finance': ['conventional', 'investigative', 'enterprising'],
	'business-management': ['enterprising', 'conventional', 'social'],
	'information-technology': ['investigative', 'realistic', 'conventional'],
	engineering: ['realistic', 'investigative', 'conventional'],
	healthcare: ['social', 'investigative', 'realistic'],
	education: ['social', 'artistic', 'enterprising'],
	'law-public-service': ['social', 'enterprising', 'conventional'],
	'science-research': ['investigative', 'realistic', 'conventional'],
	'creative-media': ['artistic', 'enterprising', 'social'],
	'agriculture-environment': ['realistic', 'investigative', 'social'],
	'hospitality-tourism': ['social', 'enterprising', 'conventional'],
	'trades-logistics': ['realistic', 'conventional', 'investigative'],
};

export function scoreAssessment(answers: Record<string, number>) {
	const totals = Object.keys(DIMENSION_LABELS).reduce(
		(scores, dimension) => ({ ...scores, [dimension]: 0 }),
		{} as Record<Dimension, number>,
	);
	const counts = { ...totals };

	questions.forEach((question) => {
		const value = answers[question.id];
		if (!value) return;
		totals[question.dimension] += value;
		counts[question.dimension] += 1;
	});

	const scores = Object.fromEntries(
		Object.entries(totals).map(([dimension, total]) => [
			dimension,
			counts[dimension as Dimension]
				? Math.round((total / (counts[dimension as Dimension] * 5)) * 100)
				: 0,
		]),
	) as Record<Dimension, number>;
	const ordered = Object.entries(scores).sort((a, b) => b[1] - a[1]);
	const answerValues = Object.values(answers).filter(Boolean);
	const spread = ordered.length > 1 ? ordered[0][1] - ordered[ordered.length - 1][1] : 0;
	const completion = answerValues.length / questions.length;
	const confidence = Math.round(Math.min(100, completion * 75 + Math.min(spread, 40) * 0.625));

	return { scores, ordered, confidence };
}

export function matchCareers(
	careers: CareerCandidate[],
	scores: Record<Dimension, number>,
): CareerMatch[] {
	return careers
		.map((career) => {
			const categorySlug = career.career_categories?.slug || '';
			const dimensions = categoryDimensions[categorySlug] || ['investigative', 'social', 'conventional'] as Dimension[];
			const weightedScore = dimensions.reduce(
				(sum, dimension, index) => sum + scores[dimension] * (3 - index),
				0,
			) / 6;
			const topReasons = dimensions
				.map((dimension) => ({ dimension, score: scores[dimension] }))
				.sort((a, b) => b.score - a.score)
				.slice(0, 2)
				.map(({ dimension }) => `Matches your ${DIMENSION_LABELS[dimension].toLowerCase()} profile`);

			return {
				...career,
				matchScore: Math.round(weightedScore),
				reasons: topReasons,
			};
		})
		.sort((a, b) => b.matchScore - a.matchScore || a.title.localeCompare(b.title))
		.slice(0, 8);
}
