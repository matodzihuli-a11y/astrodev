alter table public.qualifications
  add column if not exists field_of_study text;

update public.qualifications
set field_of_study = case
  when lower(name) ~ '(engineering|engineer)' then 'Engineering'
  when lower(name) ~ '(health|nursing|medicine|medical|pharmacy|therapy|clinical)' then 'Health Sciences'
  when lower(name) ~ '(education|teaching|teacher)' then 'Education'
  when lower(name) ~ '(information technology|computer science|computing|software|informatics|data science)' then 'Information Technology'
  when lower(name) ~ '(law|legal)' then 'Law'
  when lower(name) ~ '(accounting|finance|business|management|commerce|economics|marketing|human resource)' then 'Business and Management'
  when lower(name) ~ '(agriculture|agricultural|horticulture|forestry)' then 'Agriculture'
  when lower(name) ~ '(architecture|construction|building|town planning|quantity survey)' then 'Architecture and Built Environment'
  when lower(name) ~ '(environment|conservation|nature|sustainability)' then 'Environmental Studies'
  when lower(name) ~ '(hospitality|tourism|culinary|hotel)' then 'Hospitality and Tourism'
  when lower(name) ~ '(social work|social science|psychology|human settlements|sociology)' then 'Social Sciences'
  when lower(name) ~ '(art|design|music|film|media|communication|language|history|philosophy)' then 'Arts and Humanities'
  when lower(name) ~ '(science|scientific|biology|chemistry|physics|mathematics|statistics|geology)' then 'Science'
  else 'Other'
end
where field_of_study is null or btrim(field_of_study) = '';

create index if not exists idx_qualifications_field_of_study
  on public.qualifications(field_of_study);
