from pathlib import Path
import pandas as pd
p=Path('/mnt/data'); out=p/'master_harmonized';out.mkdir(exist_ok=True)
files=sorted((p/'can_harmonized').glob('*.csv'))+sorted(f for f in p.glob('USA_0*.csv') if 'reconciliation' not in f.name)
ages={'< 1 Year':'pediatric','1-5 Years':'pediatric','6-10 Years':'pediatric','11-17 Years':'pediatric','18-34 Years':'adult','35-49 Years':'adult','50-64 Years':'adult','65 +':'adult','Unknown':'unknown'}
audit=[]
for f in files:
 d=pd.read_csv(f,dtype=str,keep_default_na=False); original=d.copy(); code=f.name[:6]; n=len(d)
 if 'source_age_band' in d: d['age_band']=d.source_age_band
 if 'age_band' in d:
  a=d.age_band.map(ages); assert a.notna().all(),f
  if 'age_classification' in d: assert (a==d.age_classification).all(),f
  else:d['age_classification']=a
 if code.startswith('USA'):
  d.loc[d.geography_code=='DC','geography_level']='district'
  d['geography_basis']=d.geography_basis.replace({'center_state':'transplant_center_location'})
  d['age_basis']={'USA_01':'recipient_at_transplant','USA_02':'current_age','USA_03':'age_at_removal','USA_04':'recipient_at_transplant','USA_05':'age_at_listing'}[code]
  if 'transplant_count' in d:d['measurement_unit']='transplants'
  d['period_type']='snapshot' if code=='USA_02' else ('partial_year' if 'partial' in f.name else 'annual')
  if 'partial' in f.name:d['period_end']='2026-10-31'
 else:
  d['period_type']='snapshot' if code in ['CAN_03','CAN_04','CAN_13','CAN_14','CAN_15'] else ('annual_reference' if code in ['CAN_11','CAN_12'] else 'annual')
  if 'transplant_count' in d:d['measurement_unit']='transplants'
  if 'patient_count' in d:d['measurement_unit']='patients'
  if code=='CAN_11':d['measurement_unit']='physicians'
  if code=='CAN_15':d['measurement_unit']='directory_entries'
  if code in ['CAN_01','CAN_03','CAN_05']:d['organ_scope']='kidney_single_or_en_bloc'
  if code in ['CAN_02','CAN_04','CAN_06']:d['organ_scope']='kidney_combined_organ'
  if code=='CAN_07':d['organ_scope']='kidney_single_or_en_bloc'
 d['aggregation_level']='detailed_age_band' if 'age_band' in d else 'standardized_age_or_source_grain'
 d['dataset_id']=code
 d['geography_aggregation']=d.geography_level.map(lambda x:'national' if x=='national' else 'subnational')
 target=out/f.name;d.to_csv(target,index=False); r=pd.read_csv(target,dtype=str,keep_default_na=False)
 changed=[c for c in original if not original[c].equals(r[c])]; assert set(changed)<= {'geography_level','geography_basis'},(f,changed)
 assert len(r)==n
 audit.append({'file':f.name,'rows':n,'added_columns':';'.join(c for c in r if c not in original),'modified_columns':';'.join(changed),'original_values_preserved_except_documented_metadata':True,'row_count_preserved':True})
pd.DataFrame(audit).to_csv(p/'QA_02_metadata_audit.csv',index=False)
print(pd.DataFrame(audit).groupby(pd.DataFrame(audit).file.str[:3]).rows.agg(['count','sum']));print('total',len(audit),sum(x['rows'] for x in audit));print('changed',[(x['file'],x['modified_columns']) for x in audit if x['modified_columns']])
