/*create by_cbotos,by_clm_type in public schema*/


PROC IMPORT DATAFILE= PSFproj
			OUT= source 
			DBMS=xlsx REPLACE;
range="Type_Of_Service$A4:E116";
getnames=no;
RUN;


proc sql ;/* &tos_table: Recode origian tos_cd to CBO TOS, when ... then ...*/

select "when tos_cd = '"
		||put(A,z3.)
		||"' then '"
		||C||"'"
into: tos_table separated by " "
from source;

quit;

%put &tos_table;

proc sql;/*cbo version tos (Col C) spending variable names*/

create table toslist as 
select distinct(C) as c from source;

select "'MDCD_FFS_"||compress(C)||"'" into: mdcd_ffs_tos separated by ","
	from toslist;
select "'MDCD_MCO_"||compress(C)||"'" into: mdcd_mco_tos separated by ","
	from toslist;
select "'CHIP_FFS_"||compress(C)||"'" into: chip_ffs_tos separated by ","
	from toslist;
select "'CHIP_MCO_"||compress(C)||"'" into: chip_mco_tos separated by ","
	from toslist;

quit;

%put &mdcd_ffs_tos;

%macro tos(file);/*assign tos_cd from claim lines to headers;*/

title "&file.";

execute (

/*sum of line_mdcd_pd_amt at clm_id/tos_cd level */
create temp table &file.1 as 
select clm_id,tos_cd, sum(line_mdcd_pd_amt) as line_mdcd_pd_amt 
		from medicaid.taf_&file._line_20&yr. 
group by clm_id,tos_cd 
;
		
/*max_pd: highest line_mdcd_pd_amt at clm_id level*/
create temp table &file.2 as 
select *, max(line_mdcd_pd_amt) over (partition by clm_id) as max_pd
	from 	&file.1;

/* choose tos_cd with highest line_mdcd_pd_amt*/
create temp table &file.3 as
select clm_id,min(tos_cd) as tos_cd
	from &file.2
	where line_mdcd_pd_amt = max_pd or (max_pd is null)
	group by clm_id;

) by myrs;	


execute (
	create temp table &file. as 
	select msis_id, submtg_state_cd,h.clm_id,clm_type_cd,mdcd_pd_amt ,tos_cd
			%if &yr > 19 %then ,fed_srvc_ctgry_cd ;
			from medicaid.Taf_&file._header_20&yr. h left join &file.3 l
			on h.clm_id = l.clm_id
) by myrs;	


/*check # of claims of each step*/
select * from connection to myrs
(
	select count(distinct(clm_id)),%tslit(&file.1) as filename
		from &file.1
	union all
	select count(distinct(clm_id)),%tslit(&file.2) as filename
		from &file.2
	where line_mdcd_pd_amt = max_pd or (max_pd is null)
	union all
	select count(distinct(clm_id)),%tslit(&file.3) as filename
		from &file.3
	union all
	select count(distinct(clm_id)),%tslit(&file.) as filename
		from &file.
	union all
	select count(distinct(clm_id)),%tslit(Taf_&file._header_20&yr.) as filename
		from medicaid.Taf_&file._header_20&yr.;
) ;	


%mend;

proc sql;/*create person level spending by clm_type_cd and cbotos*/
&connect_to_myrs; 

/*create a temp table inpatient in RS*/
%tos(inpatient)

%tos(long_term)
%tos(rx)
%tos(other_services)

/*allheaders is a file stacked by 4 types headers with clm_type_cd,tos_cd, mdcd_pd_amt*/
execute (
	create table allheaders as 
			  select * from inpatient
	union all select * from long_term
	union all select * from rx
	union all select * from other_services

) by myrs;

/*create cbotos column in allheaders2*/
execute (
create temp table allheaders2 as
select *,
		case 
				when clm_type_cd in ('1','2') then 'MDCD_FFS_'||tos
				when clm_type_cd in ('3') 	  then 'MDCD_MCO_'||tos
				when clm_type_cd in ('A','B') then 'CHIP_FFS_'||tos
				when clm_type_cd in ('C')  	  then 'CHIP_MCO_'||tos else '' end as cbotos	
		from (
				select msis_id, submtg_state_cd,mdcd_pd_amt,clm_type_cd,
					case &tos_table. else '' end as tos
				from allheaders
				where mdcd_pd_amt <> 0
				)
	)
 by myrs;	

/*--spending by  cbotos*/
execute (
create table by_cbotos as
select *
from (	select msis_id, submtg_state_cd, mdcd_pd_amt,cbotos	
		from allheaders2
	)
pivot (	sum(mdcd_pd_amt) for cbotos in (&mdcd_ffs_tos.,
										&mdcd_mco_tos.,
										&chip_ffs_tos.,
										&chip_mco_tos.
										) 
		)
) by myrs;	




/*--spending by original clm_type_cd*/
execute (
create temp table clm_type as
select *
from (select msis_id, submtg_state_cd, clm_type_cd,mdcd_pd_amt  from allheaders
	)
pivot (
	sum(mdcd_pd_amt) for clm_type_cd in ('1' as _1,
										'2' as _2,
										'3' as _3,
										'4' as _4,
										'5' as _5,
										'A', 'B' ,'C' ,'D','E' ,
										'U' ,'V' ,'W' ,'X','Y' ) 
		)
)by myrs;	

execute (
create table by_clm_type as
select 	msis_id, submtg_state_cd,
		coalesce(_1,0.0)+coalesce(U,0.0) 								as MDCD_FFS_Claims_AMT,
		coalesce(_2,0.0)+coalesce(V,0.0) 								as MDCD_Premium_AMT,		
		coalesce(_1,0.0)+coalesce(U,0.0)+coalesce(_2,0.0)+coalesce(V,0.0) 	as MDCD_Paid_AMT,	
		coalesce(_3,0.0)+coalesce(W,0.0) 									as MDCD_MCO_Claims_AMT,	
		coalesce(_1,0.0)+coalesce(U,0.0)+coalesce(_3,0.0)+coalesce(W,0.0)	as MDCD_Healthcare_AMT,	
			
		coalesce(A,0.0) 					as CHIP_FFS_Claims_AMT,	
		coalesce(B,0.0)						as CHIP_Premium_AMT,	
		coalesce(A,0.0)+coalesce(B,0.0) 	as CHIP_Paid_AMT	,
		coalesce(C,0.0) 					as CHIP_MCO_Claims_AMT,
		coalesce(A,0.0)+coalesce(C,0.0) 	as CHIP_Healthcare_AMT,

		coalesce(_4,0.0) 					as MDCD_svcs_track,	
		coalesce(_5,0.0) 					as MDCD_supplemental,	
		coalesce(D,0.0) 					as CHIP_svcs_track,	
		coalesce(E,0.0) 					as CHIP_supplemental	
		
from clm_type

) by myrs;	

/*check*/

	create table cbotos as
	select * from connection to myrs
	(
	select cbotos,sum(mdcd_pd_amt) as mdcd_pd_amt
	from allheaders2
	group by cbotos
	);

	create table sum as
	select * from connection to myrs
	(
	select sum(mdcd_pd_amt) as mdcd_pd_amt
	from allheaders
	where clm_type_cd in ('1','2','3','A','B','C')
	);

	create table sum2 as
	select * from connection to myrs
	(
	select sum(mdcd_pd_amt) as mdcd_pd_amt
	from allheaders
	where clm_type_cd not in ('1','2','3','A','B','C')
	);

/*
select * from connection to myrs
(
select sum(CHIP_FFS_premium_comp) as CHIP_FFS_premium_comp,
	sum(MCDC_MCO_inpat_hosp) as MCDC_MCO_inpat_hosp,
	sum(CHIP_MCO_inpat_hosp) as CHIP_MCO_inpat_hosp
from by_cbotos
);
*/

quit;
