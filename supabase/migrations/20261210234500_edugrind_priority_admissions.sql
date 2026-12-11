update public.institutions
set source_url = website
where website is not null
  and btrim(website) <> '';

update public.methodology_sources ms
set source_url = 'https://www.uct.ac.za/admissions/undergraduate-admissions',
    page_reference = 'Official UCT undergraduate admission information'
from public.scoring_methodologies sm
join public.institutions i on i.id = sm.institution_id
where ms.methodology_id = sm.id
  and i.name = 'University of Cape Town';

update public.methodology_sources ms
set source_url = 'https://www.uj.ac.za/admission-aid/',
    page_reference = 'Official UJ admission information'
from public.scoring_methodologies sm
join public.institutions i on i.id = sm.institution_id
where ms.methodology_id = sm.id
  and i.name = 'University of Johannesburg';

update public.methodology_sources ms
set source_url = 'https://www.wits.ac.za/undergraduate/entry-requirements/',
    page_reference = 'Official Wits undergraduate entry requirements'
from public.scoring_methodologies sm
join public.institutions i on i.id = sm.institution_id
where ms.methodology_id = sm.id
  and i.name = 'University of the Witwatersrand';

update public.methodology_sources ms
set source_url = 'https://www.up.ac.za/programmes',
    page_reference = 'Official UP programme and admission information'
from public.scoring_methodologies sm
join public.institutions i on i.id = sm.institution_id
where ms.methodology_id = sm.id
  and i.name = 'University of Pretoria';

update public.methodology_sources ms
set source_url = 'https://www.mandela.ac.za/Study-at-Mandela/Applications',
    page_reference = 'Official NMU application information'
from public.scoring_methodologies sm
join public.institutions i on i.id = sm.institution_id
where ms.methodology_id = sm.id
  and i.name = 'Nelson Mandela University';
