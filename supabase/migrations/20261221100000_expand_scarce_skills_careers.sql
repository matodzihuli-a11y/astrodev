-- Source: Department of Higher Education and Training, National Scarce Skills
-- List: Top 100 Occupations in Demand (draft for public comment, 23 May 2014).
-- This historical source is an expansion of career guidance content and must not
-- be presented as a current scarcity ranking.

with pathways(pathway, qualification_notes) as (
  values
  (
    'engineering',
    'Study an engineering or engineering-technology qualification relevant to the discipline. Official programme examples: University of Cape Town Engineering (https://undergrad.uct.ac.za/students/study-uct-degrees-diplomas-engineering-built-environment/engineering-built-environment-undergraduate); University of the Witwatersrand Engineering (https://www.wits.ac.za/course-finder/undergraduate/ebe/); Tshwane University of Technology Engineering (https://www.tut.ac.za/engineering/); Cape Peninsula University of Technology Engineering (https://www.cput.ac.za/academic/faculties/engineering). Verify ECSA accreditation and the exact admission requirements before applying.'
  ),
  (
    'engineering_technician',
    'Relevant diplomas and technician or technology qualifications are offered through Cape Peninsula University of Technology Geomatics (https://prospectus.cput.ac.za/index.php/course/D3GMTS), Tshwane University of Technology Engineering (https://www.tut.ac.za/engineering/), University of South Africa Engineering qualifications (https://www.unisa.ac.za/sites/corporate/default/Colleges/Science,-Engineering-&-Technology), and University of Cape Town Engineering and Geomatics (https://ebe.uct.ac.za/). Confirm that the qualification matches the intended occupational and registration pathway.'
  ),
  (
    'trades',
    'Artisan routes usually combine an occupational programme, workplace learning and a trade test. Verify current programmes with Majuba TVET College (https://www.majuba.edu.za/trades-and-occupational-programmes/), Vuselela TVET College (https://vuselelacollege.co.za/occupational-programmes-artisan-trade), Eastcape Midlands TVET College (https://emcol.co.za/index.php/occupational-studies/), and uMfolozi TVET College (https://umfolozicollege.co.za/courses/). Intake availability and trade-specific workplace requirements change.'
  ),
  (
    'accounting',
    'Relevant commerce, accounting, finance, auditing or actuarial study is available through University of Cape Town Commerce (https://commerce.uct.ac.za/applying-commerce/undergraduate-studies?subsite=50), University of the Witwatersrand Accounting (https://www.wits.ac.za/course-finder/undergraduate/clm/accounting/), Stellenbosch Actuarial Science (https://www.su.ac.za/en/programmes/undergraduate/bcom-actuarial-science), and Vaal University of Technology Management Sciences (https://vut.ac.za/en_gb/management-sciences-programmes-vaal-university-of-technology/). Professional designations may require additional exams and verified work experience.'
  ),
  (
    'business',
    'Relevant management, commerce, logistics, marketing, retail or HR qualifications are available through University of Cape Town Commerce (https://commerce.uct.ac.za/applying-commerce/undergraduate-studies?subsite=50), University of the Witwatersrand Commerce (https://www.wits.ac.za/course-finder/undergraduate/clm/bcom/), University of South Africa Business qualifications (https://www.unisa.ac.za/sites/corporate/default/Apply-for-admission/Undergraduate-qualifications), and Vaal University of Technology Management Sciences (https://vut.ac.za/en_gb/management-sciences-programmes-vaal-university-of-technology/). Match the chosen qualification to the employer and specialism.'
  ),
  (
    'ict',
    'Relevant computing, information systems, software and networking qualifications are offered through University of Cape Town Commerce and Science (https://commerce.uct.ac.za/applying-commerce/undergraduate-studies?subsite=50), University of the Witwatersrand Information Systems (https://www.wits.ac.za/course-finder/undergraduate/clm/information-systems/), Cape Peninsula University of Technology ICT Applications Development (https://prospectus.cput.ac.za/index.php/course/DPICTA), and University of South Africa Information Technology (https://www.unisa.ac.za/sites/corporate/default/Apply-for-admission/Undergraduate-qualifications). Confirm whether an employer also expects a portfolio, vendor certification or postgraduate study.'
  ),
  (
    'nursing',
    'A recognised nursing qualification and South African Nursing Council pathway are required. Programme examples are University of the Witwatersrand Nursing (https://www.wits.ac.za/course-finder/undergraduate/health/nursing/), Stellenbosch Nursing (https://www.su.ac.za/en/programmes/undergraduate/bachelor-nursing), University of KwaZulu-Natal Nursing (https://health-sciences.ukzn.ac.za/degrees/bachelor-of-nursing/), and University of Johannesburg Nursing (https://www.uj.ac.za/university-courses/bachelor-of-nursing/). Confirm the exact programme, registration category and selection requirements.'
  ),
  (
    'medicine',
    'Medical practice requires an accredited medical degree and the applicable registration and internship pathway. Programme examples are University of Cape Town Health Sciences (https://health.uct.ac.za/home/undergraduate-programmes), University of the Witwatersrand Medicine and Surgery (https://www.wits.ac.za/course-finder/undergraduate/health/medicine-and-surgery/), Stellenbosch MBChB (https://www.su.ac.za/en/programmes/undergraduate/mbchb), and University of Limpopo School of Medicine (https://www.ul.ac.za/faculty-of-health-sciences/school-of-medicine/). Confirm current selection requirements.'
  ),
  (
    'pharmacy',
    'A recognised pharmacy degree and South African Pharmacy Council route are required. Programme examples are University of the Witwatersrand Pharmacy (https://www.wits.ac.za/course-finder/undergraduate/health/pharmacy/), University of KwaZulu-Natal Pharmacy (https://health-sciences.ukzn.ac.za/degrees/bachelor-of-pharmacy/), North-West University Pharmacy (https://health-sciences.nwu.ac.za/pharmacy/study-pharmacy), and Rhodes University Pharmacy (https://www.ru.ac.za/admissiongateway/application/curriculumselection/pharmacy/index.html).'
  ),
  (
    'veterinary',
    'The veterinary practitioner route requires the University of Pretoria veterinary programme (https://www.up.ac.za/programmes/undergraduate/bachelor-of-veterinary-science-bvsc/2026). Related animal-health study can be researched at Tshwane University of Technology (https://www.tut.ac.za/science/biomedical-sciences/), University of South Africa Animal Health (https://www.unisa.ac.za/sites/myunisa/default/Register/Undergraduate-&-honours-qualifications/), and University of Venda Animal Science (https://www.univen.ac.za/programmes/bachelor-of-science-in-agriculture-animal-science/), but these related qualifications do not automatically qualify a person as a veterinarian.'
  ),
  (
    'science',
    'Relevant natural-science, agricultural, environmental or laboratory pathways are offered through University of the Witwatersrand Geological Sciences (https://www.wits.ac.za/course-finder/undergraduate/science/geological-sciences/), Stellenbosch Earth Science (https://www.su.ac.za/en/programmes/undergraduate/bsc-earth-science), University of KwaZulu-Natal Environmental Science (https://agriculture-science.ukzn.ac.za/qualification/bachelor-of-science-in-environmental-science/), and University of Venda Agriculture (https://www.univen.ac.za/faculties/sciences-agriculture-and-engineering/). Select the qualification according to the specialism and registration body.'
  ),
  (
    'laboratory',
    'Relevant medical laboratory or forensic qualifications are available through Cape Peninsula University of Technology Medical Laboratory Science (https://prospectus.cput.ac.za/course/BPMLSC), Tshwane University of Technology Biomedical Sciences (https://www.tut.ac.za/science/biomedical-sciences/), University of the Free State Genetics and related science (https://www.ufs.ac.za/natagri/departments-and-divisions/genetics-home), and University of the Witwatersrand Forensic Sciences (https://www.wits.ac.za/course-finder/postgraduate/health/bhschons-forensic-sciences/). Check whether the role requires a regulated health-sciences qualification or a scientific postgraduate route.'
  ),
  (
    'education',
    'Teaching pathways are offered through University of the Witwatersrand Education (https://www.wits.ac.za/course-finder/undergraduate/humanities/education/), University of South Africa Education (https://www.unisa.ac.za/sites/corporate/default/Colleges/Education), North-West University Education (https://education.nwu.ac.za/), and University of KwaZulu-Natal Technical and Vocational Teaching (https://education.ukzn.ac.za/programmes/advanced-diploma-technical-and-vocational-teaching-advdip-tvt/). Confirm South African Council for Educators registration, subject combinations and phase requirements.'
  ),
  (
    'training',
    'Occupational training and adult-education routes can be explored through Cape Peninsula University of Technology training programmes (https://www.cput.ac.za/study-at-cput/short-courses/training-centres/all-courses/occupational-certificate-learning-and-development-practitioner), University of South Africa Adult Basic Education (https://www.unisa.ac.za/sites/corporate/default/Colleges/Education/Schools,-departments,-centres-&-instututes/School-of-Educational-Studies/Department-of-Adult-Basic-Education), University of KwaZulu-Natal Technical and Vocational Teaching (https://education.ukzn.ac.za/programmes/advanced-diploma-technical-and-vocational-teaching-advdip-tvt/), and North-West University Education (https://education.nwu.ac.za/). Verify the required facilitator, assessor or occupational qualification.'
  ),
  (
    'law_public',
    'Relevant law, legal-services and public-administration study can be explored through University of the Witwatersrand Law (https://www.wits.ac.za/course-finder/undergraduate/clm/law/), Vaal University of Technology Legal Sciences (https://vut.ac.za/nso/legal-sciences/), Cape Peninsula University of Technology Public Administration (https://prospectus.cput.ac.za/course/D3PBAD), and University of South Africa Law and Public Administration qualifications (https://www.unisa.ac.za/sites/corporate/default/Apply-for-admission/Undergraduate-qualifications). Regulated legal roles require the correct professional-admission pathway.'
  ),
  (
    'architecture_planning',
    'Architecture, industrial design, planning and surveying pathways are offered through University of Cape Town Architecture and Planning (https://ebe.uct.ac.za/school-apg), University of the Witwatersrand Built Environment (https://www.wits.ac.za/ebe/), Tshwane University of Technology Architecture and Industrial Design (https://www.tut.ac.za/engineering/architecture-and-industrial-design/), and Cape Peninsula University of Technology Design and Architecture (https://www.cput.ac.za/academic/faculties/applied-sciences). Confirm professional accreditation with the relevant council.'
  ),
  (
    'hospitality_agriculture',
    'Related study and vocational pathways are offered by University of Mpumalanga Agriculture (https://www.ump.ac.za/Study-with-us/Faculties-and-Schools/Faculty-of-Agriculture,-Health-and-Natural-Science), Cape Peninsula University of Technology Tourism (https://prospectus.cput.ac.za/course/D3TMNG), University of South Africa Tourism (https://www.unisa.ac.za/sites/corporate/default/Apply-for-admission/Undergraduate-qualifications), and University of Johannesburg Tourism and Hospitality (https://www.uj.ac.za/faculties/college-of-business-and-economics/schools/school-of-tourism-and-hospitality-sth/).'
  )
),
scarce_careers(title, slug, category_slug, pathway) as (
  values
    ('Electrical Engineer', 'electrical-engineer', 'engineering', 'engineering'),
    ('Civil Engineer', 'civil-engineer', 'engineering', 'engineering'),
    ('Mechanical Engineer', 'mechanical-engineer', 'engineering', 'engineering'),
    ('Quantity Surveyor', 'quantity-surveyor', 'engineering', 'architecture_planning'),
    ('Programme or Project Manager', 'programme-or-project-manager', 'business-management', 'business'),
    ('Finance Manager', 'finance-manager', 'accounting-finance', 'accounting'),
    ('Physical and Engineering Science Technician', 'physical-and-engineering-science-technician', 'engineering', 'engineering_technician'),
    ('Industrial and Production Engineer', 'industrial-and-production-engineer', 'engineering', 'engineering'),
    ('Electrician', 'electrician', 'trades-logistics', 'trades'),
    ('Chemical Engineer', 'chemical-engineer', 'engineering', 'engineering'),
    ('Construction Project Manager', 'construction-project-manager', 'business-management', 'architecture_planning'),
    ('Mining Engineer', 'mining-engineer', 'engineering', 'engineering'),
    ('Accountant', 'accountant', 'accounting-finance', 'accounting'),
    ('Energy Engineer', 'energy-engineer', 'engineering', 'engineering'),
    ('Materials Engineer', 'materials-engineer', 'engineering', 'engineering'),
    ('Electronics Engineer', 'electronics-engineer', 'engineering', 'engineering'),
    ('Metallurgical Engineer', 'metallurgical-engineer', 'engineering', 'engineering'),
    ('Medical Superintendent or Public Health Manager', 'medical-superintendent-or-public-health-manager', 'healthcare', 'business'),
    ('Telecommunications Engineer', 'telecommunications-engineer', 'engineering', 'engineering'),
    ('Energy Engineering Technologist', 'energy-engineering-technologist', 'engineering', 'engineering'),
    ('Millwright', 'millwright', 'trades-logistics', 'trades'),
    ('Public Health Physician', 'public-health-physician', 'healthcare', 'medicine'),
    ('Nursing Professional', 'nursing-professional', 'healthcare', 'nursing'),
    ('Registered Nurse - Child and Family Health', 'registered-nurse-child-and-family-health', 'healthcare', 'nursing'),
    ('General Medical Practitioner', 'general-medical-practitioner', 'healthcare', 'medicine'),
    ('Veterinarian', 'veterinarian', 'healthcare', 'veterinary'),
    ('Industrial Pharmacist', 'industrial-pharmacist', 'healthcare', 'pharmacy'),
    ('ICT Systems Analyst', 'ict-systems-analyst', 'information-technology', 'ict'),
    ('Geologist', 'geologist', 'science-research', 'science'),
    ('Hospital Pharmacist', 'hospital-pharmacist', 'healthcare', 'pharmacy'),
    ('Boilermaker', 'boilermaker', 'trades-logistics', 'trades'),
    ('Fitter and Turner', 'fitter-and-turner', 'trades-logistics', 'trades'),
    ('Carpenter and Joiner', 'carpenter-and-joiner', 'trades-logistics', 'trades'),
    ('Welder', 'welder', 'trades-logistics', 'trades'),
    ('Environmental Engineer', 'environmental-engineer', 'engineering', 'engineering'),
    ('Retail Pharmacist', 'retail-pharmacist', 'healthcare', 'pharmacy'),
    ('Manufacturing Manager', 'manufacturing-manager', 'business-management', 'business'),
    ('SHEQ Practitioner', 'sheq-practitioner', 'law-public-service', 'law_public'),
    ('Vocational or Further Education Teacher', 'vocational-or-further-education-teacher', 'education', 'education'),
    ('Natural Science Teacher - Grade 10 to 12', 'natural-science-teacher-grade-10-to-12', 'education', 'education'),
    ('Plumber', 'plumber', 'trades-logistics', 'trades'),
    ('Automotive Motor Mechanic', 'automotive-motor-mechanic', 'trades-logistics', 'trades'),
    ('Agricultural Engineer', 'agricultural-engineer', 'engineering', 'engineering'),
    ('Foundational Phase School Teacher', 'foundational-phase-school-teacher', 'education', 'education'),
    ('Mechanical Engineering Technologist', 'mechanical-engineering-technologist', 'engineering', 'engineering'),
    ('Software Developer', 'software-developer', 'information-technology', 'ict'),
    ('Toolmaker', 'toolmaker', 'trades-logistics', 'trades'),
    ('Electrical Engineering Technologist', 'electrical-engineering-technologist', 'engineering', 'engineering'),
    ('Land Surveyor', 'land-surveyor', 'engineering', 'architecture_planning'),
    ('Diesel Mechanic', 'diesel-mechanic', 'trades-logistics', 'trades'),
    ('Electronic Instrument Trades Worker', 'electronic-instrument-trades-worker', 'trades-logistics', 'trades'),
    ('Sales and Marketing Manager', 'sales-and-marketing-manager', 'business-management', 'business'),
    ('Mathematics Teacher - Primary', 'mathematics-teacher-primary', 'education', 'education'),
    ('Metal Fabricator', 'metal-fabricator', 'trades-logistics', 'trades'),
    ('Industrial Machinery Mechanic', 'industrial-machinery-mechanic', 'trades-logistics', 'trades'),
    ('Draughtsperson', 'draughtsperson', 'engineering', 'engineering_technician'),
    ('Actuary', 'actuary', 'accounting-finance', 'accounting'),
    ('Agricultural Scientist', 'agricultural-scientist', 'agriculture-environment', 'science'),
    ('Retail Buyer', 'retail-buyer', 'business-management', 'business'),
    ('Air Conditioning and Mechanical Services Plumber', 'air-conditioning-and-mechanical-services-plumber', 'trades-logistics', 'trades'),
    ('Automotive Electrician', 'automotive-electrician', 'trades-logistics', 'trades'),
    ('Supply and Distribution Manager', 'supply-and-distribution-manager', 'trades-logistics', 'business'),
    ('Civil Engineering Technologist', 'civil-engineering-technologist', 'engineering', 'engineering'),
    ('Materials Engineering Technologist', 'materials-engineering-technologist', 'engineering', 'engineering'),
    ('Electrical Installation Inspector', 'electrical-installation-inspector', 'trades-logistics', 'trades'),
    ('ICT Project Manager', 'ict-project-manager', 'information-technology', 'ict'),
    ('Mining Engineering Technologist', 'mining-engineering-technologist', 'engineering', 'engineering'),
    ('Metallurgical Engineering Technologist', 'metallurgical-engineering-technologist', 'engineering', 'engineering'),
    ('Electronics Engineering Technologist', 'electronics-engineering-technologist', 'engineering', 'engineering'),
    ('Computer Network and Systems Engineer', 'computer-network-and-systems-engineer', 'information-technology', 'ict'),
    ('Mechatronics Technician', 'mechatronics-technician', 'engineering', 'engineering_technician'),
    ('Research and Development Manager', 'research-and-development-manager', 'science-research', 'business'),
    ('Chemical Engineering Technologist', 'chemical-engineering-technologist', 'engineering', 'engineering'),
    ('Architect', 'architect', 'creative-media', 'architecture_planning'),
    ('Mathematics Teacher - Grades 10 to 12', 'mathematics-teacher-grades-10-to-12', 'education', 'education'),
    ('Pressure Welder', 'pressure-welder', 'trades-logistics', 'trades'),
    ('Retail Manager', 'retail-manager', 'business-management', 'business'),
    ('Earthmoving and Plant Operator', 'earthmoving-and-plant-operator', 'trades-logistics', 'trades'),
    ('Computer Network Technician', 'computer-network-technician', 'information-technology', 'ict'),
    ('Personnel or Human Resource Manager', 'personnel-or-human-resource-manager', 'business-management', 'business'),
    ('Environmental Manager', 'environmental-manager', 'agriculture-environment', 'business'),
    ('Production or Operations Manager', 'production-or-operations-manager', 'business-management', 'business'),
    ('Urban and Regional Planner', 'urban-and-regional-planner', 'engineering', 'architecture_planning'),
    ('Network Analyst', 'network-analyst', 'information-technology', 'ict'),
    ('Industrial Designer', 'industrial-designer', 'creative-media', 'architecture_planning'),
    ('Local Authority Manager', 'local-authority-manager', 'law-public-service', 'law_public'),
    ('Financial Investment Advisor', 'financial-investment-advisor', 'accounting-finance', 'accounting'),
    ('Health and Safety Manager', 'health-and-safety-manager', 'law-public-service', 'law_public'),
    ('Water Quality Analyst', 'water-quality-analyst', 'science-research', 'laboratory'),
    ('Logistics Manager', 'logistics-manager', 'trades-logistics', 'business'),
    ('Chief Information Officer', 'chief-information-officer', 'information-technology', 'ict'),
    ('Occupational Instructor or Trainer', 'occupational-instructor-or-trainer', 'education', 'training'),
    ('Corporate General Manager', 'corporate-general-manager', 'business-management', 'business'),
    ('External Auditor', 'external-auditor', 'accounting-finance', 'accounting'),
    ('Ship''s Engineer', 'ships-engineer', 'trades-logistics', 'engineering'),
    ('Rigger', 'rigger', 'trades-logistics', 'trades'),
    ('Forestry Technician', 'forestry-technician', 'agriculture-environment', 'science'),
    ('Quality Systems Manager', 'quality-systems-manager', 'business-management', 'business'),
    ('Medical Scientist', 'medical-scientist', 'science-research', 'laboratory')
)
insert into public.careers (
  category_id,
  title,
  slug,
  short_description,
  overview,
  responsibilities,
  work_environment,
  career_level,
  qualification_notes,
  registration_notes,
  status
)
select
  category.id,
  item.title,
  item.slug,
  'Research the work, study routes and entry requirements for ' || item.title || '.',
  item.title || ' was included in the Department of Higher Education and Training''s 2014 National Scarce Skills List. Use this profile as a starting point and confirm current demand, entry requirements and registration rules.',
  '[]'::jsonb,
  'The working environment depends on the employer, sector and role specialisation.',
  'Entry to senior',
  pathway.qualification_notes,
  'Confirm current professional-body, SETA, trade-test, licensing or employer requirements for this occupation.',
  'published'
from scarce_careers item
join public.career_categories category on category.slug = item.category_slug
join pathways pathway on pathway.pathway = item.pathway
on conflict (slug) do update set
  category_id = excluded.category_id,
  title = excluded.title,
  short_description = excluded.short_description,
  overview = excluded.overview,
  qualification_notes = excluded.qualification_notes,
  registration_notes = excluded.registration_notes,
  status = excluded.status,
  updated_at = now();
