

proc sql;/*output column names as SAS datasets*/
connect using medicaid as myrs;

execute (set search_path to '$user', public, medicaid;
		) by myrs;

create table mco as
select * from connection to myrs
	(
		select *
		from pg_table_def
		where	schemaname='public' and 
				tablename ='mco' ;
	) ;

create table by_clm_type as
select * from connection to myrs
	(
		select *
		from pg_table_def
		where	schemaname='public' and 
				tablename ='by_clm_type' ;
	) ;

create table by_cbotos as
select * from connection to myrs
	(
		select *
		from pg_table_def
		where	schemaname='public' and 
				tablename ='by_cbotos' ;
	) ;

proc sql ;
	select column into: mlist separated by ','
	from mco
	where column not in ('msis_id', 'submtg_state_cd' );
quit;
	%put &mlist;

proc sql ;
	select 'nvl('||
			column||
			', 0.0) as ' ||
			column into: clist separated by ','
	from by_clm_type
	where column not in ('msis_id', 'submtg_state_cd' );
quit;
	%put &clist;


proc sql ;
	select 'nvl('||
			column||
			', 0.0) as ' ||
			column into: tlist separated by ','
	from by_cbotos
	where column not in ('msis_id', 'submtg_state_cd' );
quit;
	%put &tlist;


proc sql;/*create a list of PAD HCPCS codes*/
select "'"||trim(hcpcs)||"'" into: PAD separated by ','
from p.pad_20&yr.
;

%put &pad;

proc sql;/*create public.PAD&yr. */
&connect_to_myrs; 

execute(

	create temp table PADspending as
	select msis_id, submtg_state_cd,l.clm_id,
			clm_type_cd,
			line_mdcd_pd_amt
	from medicaid.taf_other_services_header_20&yr. h 
	right join (select clm_id,line_mdcd_pd_amt
				from medicaid.taf_other_services_line_20&yr.
				where line_prcdr_cd in (&pad.)
				) l
	on h.clm_id = l.clm_id
) by myrs;

/*PAD spending by clm_type*/
	select * from connection to myrs (
		select clm_type_cd,
				sum(line_mdcd_pd_amt) from PADspending
		group by 1 
		order by 1
	);

execute(

	create temp table PAD&yr. as 
	select msis_id, submtg_state_cd,
		sum(case when clm_type_cd ='1' then line_mdcd_pd_amt else 0 end) as MDCD_FFS_PAD,
		sum(case when clm_type_cd ='3' then line_mdcd_pd_amt else 0 end) as MDCD_MCO_PAD,
		sum(case when clm_type_cd ='A' then line_mdcd_pd_amt else 0 end) as CHIP_FFS_PAD,
		sum(case when clm_type_cd ='C' then line_mdcd_pd_amt else 0 end) as CHIP_MCO_PAD
	from padspending
	group by 1,2
	order by 1,2
) by myrs;

/*fill the missing spending by zero in the temp table*/
execute(

	create temp table psf_derived_table as
	select e.*,
		&mlist, &clist , &tlist, 
		MDCD_FFS_PAD,
		MDCD_MCO_PAD,
		CHIP_FFS_PAD,
		CHIP_MCO_PAD

	from elig					e 
		left join mco			m
			on 	e.msis_id = m.msis_id AND 
				e.submtg_state_cd = m .submtg_state_cd 
		left join by_clm_type	c
			on 	e.msis_id = c.msis_id AND 
				e.submtg_state_cd = c.submtg_state_cd 
		left join by_cbotos		t
			on 	e.msis_id = t.msis_id AND 
				e.submtg_state_cd = t.submtg_state_cd 
		left join pad&yr. 		p
			on 	e.msis_id = p.msis_id AND 
				e.submtg_state_cd = p.submtg_state_cd 
) by myrs;

execute(

	create table psf_derived_table_20&yr. as
	select *,
		
		mdcd_ffs_premium_comp	+ mdcd_mco_premium_comp as mdcd_premium_comp,
		mdcd_ffs_premium_pahp	+ mdcd_mco_premium_pahp as mdcd_premium_pahp,
		mdcd_ffs_premium_pccm	+  mdcd_mco_premium_pccm as mdcd_premium_pccm,
		mdcd_ffs_premium_private +  mdcd_mco_premium_private as mdcd_premium_private,

		chip_ffs_premium_comp	+  chip_mco_premium_comp as  chip_premium_comp,
		chip_ffs_premium_pahp	+  chip_mco_premium_pahp as chip_premium_pahp,
		chip_ffs_premium_pccm	+  chip_mco_premium_pccm as chip_premium_pccm,
		chip_ffs_premium_private +  chip_mco_premium_private as chip_premium_private,

	/*	******FFS Service Categories****** */

		MDCD_FFS_cahs +
		MDCD_FFS_emergencydept +
		MDCD_FFS_imd +
		MDCD_FFS_inpat_hosp+
		MDCD_FFS_inpat_mental 		as Baseline_FFS_hospital,

		MDCD_FFS_nurse_practitioner +
		MDCD_FFS_oth_practitioner +
		MDCD_FFS_dental +
		MDCD_FFS_physician 			as Baseline_FFS_physician,

		MDCD_FFS_epsdt +
		MDCD_FFS_lab_radiol +
		MDCD_FFS_outpat_hosp +
		MDCD_FFS_rural_health +
		MDCD_FFS_DME +
		MDCD_FFS_casemgmt +
		MDCD_FFS_clinic +
		MDCD_FFS_hospice +
		MDCD_FFS_midwife +
		MDCD_FFS_nemt +
		MDCD_FFS_occ_therapy +
		MDCD_FFS_oth_therapy +
		MDCD_FFS_other +
		MDCD_FFS_outpat_mental +
		MDCD_FFS_phys_therapy +
		MDCD_FFS_rehab +
		MDCD_FFS_sterilizations +
		MDCD_FFS_tarcasemgmt 		as Baseline_FFS_other_acute,

		MDCD_FFS_drugs +
		MDCD_FFS_rebates 			as Baseline_FFS_Rx_drugs ,

		MDCD_FFS_icfmr +
		MDCD_FFS_inst_ltss +
		MDCD_FFS_snf  				as Baseline_FFS_ltss_inst,

		MDCD_FFS_hcbs +
		MDCD_FFS_homehealth +
		MDCD_FFS_personalcare +
		MDCD_FFS_private_nursing 	as Baseline_FFS_ltss_noninst,

		mdcd_ffs_pccm				as Baseline_FFS_pccm ,

	/*	******MCO Service Categories*******/

		MDCD_MCO_cahs +
		MDCD_MCO_emergencydept +
		MDCD_MCO_imd +
		MDCD_MCO_inpat_hosp +
		MDCD_MCO_inpat_mental 		as Baseline_MCO_hospital,

		MDCD_MCO_nurse_practitioner +
		MDCD_MCO_oth_practitioner +
		MDCD_MCO_dental +
		MDCD_MCO_physician 			as Baseline_MCO_physician,

		MDCD_MCO_epsdt +
		MDCD_MCO_lab_radiol +
		MDCD_MCO_outpat_hosp +
		MDCD_MCO_rural_health +
		MDCD_MCO_DME +
		MDCD_MCO_casemgmt +
		MDCD_MCO_clinic +
		MDCD_MCO_hospice +
		MDCD_MCO_midwife +
		MDCD_MCO_nemt +
		MDCD_MCO_occ_therapy +
		MDCD_MCO_oth_therapy +
		MDCD_MCO_other +
		MDCD_MCO_outpat_mental +
		MDCD_MCO_phys_therapy +
		MDCD_MCO_rehab +
		MDCD_MCO_sterilizations +
		MDCD_MCO_tarcasemgmt 		as Baseline_MCO_other_acute,

		MDCD_MCO_drugs +
		MDCD_MCO_rebates 			as Baseline_MCO_Rx_drugs,

		MDCD_MCO_icfmr +
		MDCD_MCO_inst_ltss +
		MDCD_MCO_snf 				as Baseline_MCO_ltss_inst,

		MDCD_MCO_hcbs +
		MDCD_MCO_homehealth +
		MDCD_MCO_personalcare +
		MDCD_MCO_private_nursing 	as Baseline_MCO_ltss_noninst,

		mdcd_mco_pccm		 		as Baseline_MCO_pccm ,

	/*	******Combined FFS + MCO Service Categories****** */

		Baseline_FFS_hospital 		+ Baseline_MCO_hospital 	as Baseline_hospital,
		Baseline_FFS_physician 		+ Baseline_MCO_physician 	as Baseline_physician,
		Baseline_FFS_other_acute 	+ Baseline_MCO_other_acute	as Baseline_other_acute,
		Baseline_FFS_Rx_drugs 		+ Baseline_MCO_Rx_drugs 	as Baseline_Rx_drugs, 
		Baseline_FFS_ltss_inst 		+ Baseline_MCO_ltss_inst 	as Baseline_ltss_inst,
		Baseline_FFS_ltss_noninst 	+ Baseline_MCO_ltss_noninst as Baseline_ltss_noninst, 
		Baseline_FFS_pccm 			+ Baseline_MCO_pccm 		as Baseline_pccm,

/*	reclassifiy outpat_hosp from other_acute to hospital*/

		MDCD_FFS_cahs +
		MDCD_FFS_emergencydept +
		MDCD_FFS_imd +
		MDCD_FFS_outpat_hosp +
		MDCD_FFS_inpat_hosp+
		MDCD_FFS_inpat_mental 		as Baseline_FFS_hospital_rec,

		MDCD_FFS_epsdt +
		MDCD_FFS_lab_radiol +
		MDCD_FFS_rural_health +
		MDCD_FFS_DME +
		MDCD_FFS_casemgmt +
		MDCD_FFS_clinic +
		MDCD_FFS_hospice +
		MDCD_FFS_midwife +
		MDCD_FFS_nemt +
		MDCD_FFS_occ_therapy +
		MDCD_FFS_oth_therapy +
		MDCD_FFS_other +
		MDCD_FFS_outpat_mental +
		MDCD_FFS_phys_therapy +
		MDCD_FFS_rehab +
		MDCD_FFS_sterilizations +
		MDCD_FFS_tarcasemgmt 		as Baseline_FFS_other_acute_rec,

		MDCD_MCO_cahs +
		MDCD_MCO_emergencydept +
		MDCD_MCO_imd +
		MDCD_MCO_outpat_hosp +
		MDCD_MCO_inpat_hosp+
		MDCD_MCO_inpat_mental 		as Baseline_MCO_hospital_rec,

		MDCD_MCO_epsdt +
		MDCD_MCO_lab_radiol +
		MDCD_MCO_rural_health +
		MDCD_MCO_DME +
		MDCD_MCO_casemgmt +
		MDCD_MCO_clinic +
		MDCD_MCO_hospice +
		MDCD_MCO_midwife +
		MDCD_MCO_nemt +
		MDCD_MCO_occ_therapy +
		MDCD_MCO_oth_therapy +
		MDCD_MCO_other +
		MDCD_MCO_outpat_mental +
		MDCD_MCO_phys_therapy +
		MDCD_MCO_rehab +
		MDCD_MCO_sterilizations +
		MDCD_MCO_tarcasemgmt 		as Baseline_MCO_other_acute_rec,

		Baseline_FFS_hospital_rec 		+ Baseline_MCO_hospital_rec 	as Baseline_hospital_rec,
		Baseline_FFS_other_acute_rec 	+ Baseline_MCO_other_acute_rec	as Baseline_other_acute_rec

	from psf_derived_table

) by myrs;

quit;