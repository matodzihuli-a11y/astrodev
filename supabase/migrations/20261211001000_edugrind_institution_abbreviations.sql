alter table public.institutions
  add column if not exists abbreviation text;

update public.institutions set abbreviation='CUT' where name='Central University of Technology';
update public.institutions set abbreviation='DUT' where name='Durban University of Technology';
update public.institutions set abbreviation='NMU' where name='Nelson Mandela University';
update public.institutions set abbreviation='UKZN' where name='University of KwaZulu-Natal';
update public.institutions set abbreviation='UFS' where name='University of the Free State';
update public.institutions set abbreviation='UWC' where name='University of the Western Cape';
update public.institutions set abbreviation='UCT' where name='University of Cape Town';
update public.institutions set abbreviation='Wits' where name='University of the Witwatersrand';
update public.institutions set abbreviation='SPU' where name='Sol Plaatje University';
update public.institutions set abbreviation='MUT' where name='Mangosuthu University of Technology';
update public.institutions set abbreviation='WSU' where name='Walter Sisulu University';
update public.institutions set abbreviation='UNIVEN' where name='University of Venda';
update public.institutions set abbreviation='UL' where name='University of Limpopo';
update public.institutions set abbreviation='UJ' where name='University of Johannesburg';
update public.institutions set abbreviation='CPUT' where name='Cape Peninsula University of Technology';
update public.institutions set abbreviation='UP' where name='University of Pretoria';
update public.institutions set abbreviation='TUT' where name='Tshwane University of Technology';
update public.institutions set abbreviation='NWU' where name='North-West University';
update public.institutions set abbreviation='SU' where name='Stellenbosch University';
update public.institutions set abbreviation='UFH' where name='University of Fort Hare';
update public.institutions set abbreviation='Unisa' where name='University of South Africa';
update public.institutions set abbreviation='VUT' where name='Vaal University of Technology';
update public.institutions set abbreviation='SMU' where name='Sefako Makgatho Health Sciences University';
update public.institutions set abbreviation='UMP' where name='University of Mpumalanga';
update public.institutions set abbreviation='UniZulu' where name='University of Zululand';
