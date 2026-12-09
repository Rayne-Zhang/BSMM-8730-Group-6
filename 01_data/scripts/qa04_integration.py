import pandas as pd, pathlib as P, zipfile, hashlib, json
b=P.Path('/mnt/data'); m=b/'master_harmonized'; q=b/'QA_03'; out=b/'Beyond_the_Wait_QA04.zip'; audit=[]
def check(name,ok,detail): audit.append(dict(check=name,result='pass' if ok else 'review',detail=str(detail)))
files={f.name:pd.read_csv(f,keep_default_na=False,dtype=str) for f in sorted(m.glob('*.csv'))}; n='USA_06_population_2021_2025.csv'; d=pd.read_csv(b/n,keep_default_na=False,dtype=str); d['aggregation_level']='source_grain'; d['geography_aggregation']=d.geography_level.map(lambda x:'national' if x=='national' else 'subnational'); files[n]=d
raw=pd.read_csv(b/'NST-EST2025-ALLDATA.csv',encoding='latin1',dtype=str); mism=[]
for _,r in d.iterrows():
 if int(raw.iloc[int(r.source_row)-2][r.source_column])!=int(r.population_count): mism.append(r.source_row)
check('USA06 source values',not mism,f'{len(d)} checked; {len(mism)} mismatches')
for name,d in files.items():
 check(name+' exact duplicates',not d.duplicated().any(),len(d)); check(name+' country',set(d.country_code)=={name[:3]},','.join(d.country_code.unique()))
 if 'reporting_year' in d: check(name+' period',set(d.reporting_year)<=set(map(str,range(2021,2027))),','.join(sorted(d.reporting_year.unique())))
 if name!=n:
  old=pd.read_csv(b/name,keep_default_na=False,dtype=str); check(name+' row preservation',len(old)==len(d),f'{len(old)} -> {len(d)}')
  measures=[c for c in old if c.endswith('_count') or c in ['median_duration_days','physicians_per_100k','population_denominator']]; check(name+' numeric preservation',all(old[c].equals(d[c]) for c in measures),','.join(measures))
# Compare age grains by shared analytical keys, ignoring source labels.
for name,d in files.items():
 if '_age_band_' not in name: continue
 other=name.replace('_age_band_','_'); a=files[other]; val='transplant_count' if 'transplant_count' in d else 'registration_count'; keys=[c for c in ['country_code','reporting_year','snapshot_date','geography_code','age_classification','donor_type','donor_subtype','waiting_time_band','waitlist_status','removal_reason','waitlist_status_at_transplant'] if c in d and c in a]; x=d.assign(v=pd.to_numeric(d[val])).groupby(keys,dropna=False).v.sum(); y=a.assign(v=pd.to_numeric(a[val])).groupby(keys,dropna=False).v.sum(); z=x.subtract(y,fill_value=0); check(name+' age grain totals',(z==0).all(),f'{len(z)} groups; {(z!=0).sum()} differences')
# geography alignment and population checks
for prefix,popname in [('CAN','CAN_12_population_2021_2025.csv'),('USA',n)]:
 p=files[popname]; p=p.assign(v=pd.to_numeric(p.population_count)); nat=p[p.geography_level=='national'].groupby('reporting_year').v.sum(); sub=p[(p.geography_level!='national') & ((p.geography_code!='PR') if prefix=='USA' else True)].groupby('reporting_year').v.sum(); check(prefix+' population national sum',nat.equals(sub),str((nat-sub).to_dict()))
 t=next(v for k,v in files.items() if k.startswith(prefix+'_01_') and 'age_band' not in k); missing=set(t.geography_code)-set(p.geography_code); check(prefix+' transplant geography population join',not missing,sorted(missing))
 if prefix=='USA': check('USA population-only jurisdictions',False,'No transplant records for '+', '.join(sorted(set(p.geography_code)-set(t.geography_code)))+'; absence is not confirmed zero. National transplant totals include PR; exclude PR procedures for US Census national denominator.')
check('QA01 exhaustive source coverage',False,'Not independently completed in this integration pass; prior audit files included as historical evidence.')
check('Infrastructure source PDF',False,'External report not bundled locally; source URL retained in data.')
inv=pd.read_csv(q/'dataset_inventory.csv',keep_default_na=False); inv.loc[len(inv)]={'file':n,'rows':len(d) if False else len(files[n]),'fields':len(files[n].columns),'dataset_id':'USA_06','period_type':'annual_reference','unit':'persons','organ_scope':'not_applicable','geography_aggregation':'national; subnational','age_grain':'all ages','source':'NST-EST2025-ALLDATA.csv'}
fd=pd.read_csv(q/'field_dictionary.csv',keep_default_na=False); defs={'source_fips':'Census geographic FIPS code; retain as text','reference_date':'July 1 population estimate reference date','source_column':'Original Census population estimate column','population_count':'Estimated resident population; persons'}
for c in files[n]:
 s=files[n][c]; prior=fd[fd.field==c]; fd.loc[len(fd)]={'file':n,'field':c,'definition':defs.get(c,prior.definition.iloc[0] if len(prior) else c.replace('_',' ')),'proposed_sql_type':'BIGINT' if c=='population_count' else 'SMALLINT' if c=='reporting_year' else 'DATE' if c=='reference_date' else 'VARCHAR/TEXT','blank_rows':int((s=='').sum()),'distinct_nonblank':s[s!=''].nunique(),'observed_examples':'; '.join(s[s!=''].unique()[:5]),'aggregation_rule':'Sum mutually exclusive jurisdictions within same year only; never sum national and subnational' if c=='population_count' else 'Dimension or provenance; not a measure'}
cm=pd.read_csv(q/'comparability_matrix.csv'); ix=cm.indicator=='Population'; cm.loc[ix,['datasets','comparison_status','condition_or_limitation']]=['CAN_12; USA_06','conditional','July 1 population estimates; US national excludes PR; align geographic coverage. No age-specific denominators.']; kp=pd.read_csv(q/'kpi_rules.csv'); ix=kp.kpi=='Transplants per million'; kp.loc[ix,['datasets','guardrail']]=['CAN_01; CAN_12; USA_01; USA_06','Treatment location not residence; exclude PR procedures for US national denominator; organ scope conditional; no age-specific rates.']
report=pd.DataFrame(audit); print(report.result.value_counts()); print(report[report.result!='pass'].to_string(index=False)); print('files',len(files),'rows',sum(map(len,files.values())))
readme='''# Beyond the Wait: QA-04 integration package\n\nWorking package for MySQL staging, not a final source-certified release. Study period 2021–2025; 2026 snapshot and partial-year files are supplementary.\n\nUse data/harmonized as the staging input. Detailed and standardized age files are alternative grains, not additive. National and subnational totals are alternative aggregation levels. Original cleaned and raw files are preserved separately.\n\nSee validation/QA_04_integration_audit.csv for checks performed in this pass and outstanding issues. Prior reconciliation and source audits are retained as historical artifacts, not independently recertified here. The CIHI infrastructure PDF is not included locally. No SQL schema has been finalized.\n\nPopulation: US national denominator excludes Puerto Rico; use matching procedure numerator. Missing transplant jurisdictions are not automatically zeros. Rates by treatment location are service intensity, not resident access.\n\nDo not pool medians, add MAID donors to DCC, equate registrations with patients, or treat facility counts as operational capacity. Cross-country organ definitions remain conditional.\n'''
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED) as z:
 for name,d in files.items(): z.writestr('data/harmonized/'+name,d.to_csv(index=False)); z.write(b/name,'data/cleaned_original/'+name)
 for f in b.glob('*'):
  if f.is_file() and (f.suffix=='.xlsx' or (f.suffix=='.csv' and not f.name.startswith(('CAN_','USA_','QA_','US_')) ) or f.suffix=='.webp'): z.write(f,'data/raw/'+f.name)
  elif f.is_file() and f.suffix=='.csv' and ('reconciliation' in f.name or 'audit' in f.name or 'historical_revisions' in f.name): z.write(f,'validation/prior/'+f.name)
 for name,d in [('dataset_inventory',inv),('field_dictionary',fd),('comparability_matrix',cm),('kpi_rules',kp)]: z.writestr('documentation/'+name+'.csv',d.to_csv(index=False))
 z.writestr('validation/QA_04_integration_audit.csv',report.to_csv(index=False)); z.writestr('README.md',readme); z.write(b/'qa02_harmonize.py','scripts/qa02_harmonize.py'); z.write(__file__,'scripts/qa04_integration.py')
with zipfile.ZipFile(out) as z: assert z.testzip() is None; print('zip',len(z.namelist()),out.stat().st_size)
