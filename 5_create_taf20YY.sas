 


/*import source variables list*/
%macro ImpVarNames(sheet, out);

	PROC IMPORT OUT= source 
				DATAFILE= DEsource
				DBMS=xlsx REPLACE;
	range="&sheet.$A4:H500";
	RUN;

	%global &&out;

	data source;
	set source;
	if RIF_SAS_Name in ('STATE_CD','MSIS_ID','AGE' ) then psf ='';
	run;

	proc sql noprint;
	select RIF_SAS_Name into: &out separated by ', '
	from source
	where psf='Y';
	quit;

%mend;

options validvarname=v7;
%ImpVarNames('DE Base',							debase )
%ImpVarNames('DE Managed Care Enrollment (MC)', demc )
%ImpVarNames('Waiver Program Enrollment (WVR)',	dewvr )
%ImpVarNames('DE Money Follows Person (MFP)',	demfp )
%ImpVarNames('Hlth Home & Ste Plan Optn (HSP)',	dehsp )
%ImpVarNames('DE Disability & Need (DSB)',		dedsb )
;
%put &debase.;
%let keyvars= msis_id, submtg_state_cd ;

		
proc sql;
&connect_to_myrs; 

execute(
		create table medicaid.taf20&yr._psf as
		select base.state_cd, 
			dr.*,
			&debase,
			&dedsb ,&dehsp ,&demc ,&demfp, &dewvr 
		from

			(select &keyvars,state_cd, &debase from medicaid.Taf_demog_elig_base_20&yr. ) base

			left join
			(select &keyvars, &dedsb from medicaid.Taf_demog_elig_disability_20&yr. )	d
			on base.msis_id =d.msis_id and base.submtg_state_cd = d.submtg_state_cd

			left join
			(select &keyvars, &dehsp from medicaid.Taf_demog_elig_hh_spo_20&yr. ) 		h
			on base.msis_id =h.msis_id and base.submtg_state_cd = h.submtg_state_cd

			left join
			(select &keyvars, &demc from medicaid.Taf_demog_elig_mngd_care_20&yr. )		m
			on base.msis_id =m.msis_id and base.submtg_state_cd = m.submtg_state_cd

			left join
			(select &keyvars, &demfp from medicaid.Taf_demog_elig_mny_flw_prsn_20&yr. ) f
			on base.msis_id =f.msis_id and base.submtg_state_cd = f.submtg_state_cd

			left join
			(select &keyvars, &dewvr from medicaid.Taf_demog_elig_waiver_20&yr. ) 		w
			on base.msis_id =w.msis_id and base.submtg_state_cd = w.submtg_state_cd

			left join psf_derived_table_20&yr.											dr
			on base.msis_id =dr.msis_id and base.submtg_state_cd = dr.submtg_state_cd
			
) by myrs;

quit;
