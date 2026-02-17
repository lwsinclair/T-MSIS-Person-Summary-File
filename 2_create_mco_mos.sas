	
%macro MCO_CD;
/*create monthly indicators*/
%do n = 1 %to 12;
%let m= %sysfunc(putn(&n, z2));
	greatest(
		%do  j= 1 %to 16;
		%let k= %sysfunc(putn(&j, z2));

			case when MC_PLAN_TYPE_CD_&k._&m. in ('01','04','17','60','80') then 1.000 else 0 end
			%if &J < 16 %then , ;

		%end; /*end of j loop*/
		) as mco_comp_&m. ,
	
	greatest(
		%do  j= 1 %to 16;
		%let k= %sysfunc(putn(&j, z2));

			case when MC_PLAN_TYPE_CD_&k._&m. in ('02','03','70') then 1.000 else 0 end
			%if &J < 16 %then , ;

		%end; /*end of j loop*/
		) as mco_pccm_&m. ,
	
	greatest(
		%do  j= 1 %to 16;
		%let k= %sysfunc(putn(&j, z2));

			case when MC_PLAN_TYPE_CD_&k._&m. = '18' or 
					  MC_PLAN_TYPE_CD_&k._&m. between '05' and '16' then 1.000 else 0 end
			%if &J < 16 %then , ;

		%end; /*end of j loop*/
		) as mco_noncomp_&m. ,
	
	greatest(
		%do  j= 1 %to 16;
		%let k= %sysfunc(putn(&j, z2));

			case when MC_PLAN_TYPE_CD_&k._&m. between '01' and '80' then 1.000 else 0 end
			%if &J < 16 %then , ;

		%end; /*end of j loop*/
		) as mco_&m. ,
	
%end;/*end of n loop*/

%mend;

%macro ColSum(col,colname, n);
/*count the numbers of months*/
%do i = 1 %to &n;
%let m= %sysfunc(putn(&i, z2));
 	&col._&m
	%if &i < &n %then + ;
%end; /* end of i loop*/
	as &colname.

%mend;



proc sql;
&connect_to_myrs; 


execute(

	create table mco as
	select * ,
		%colsum(mco,		mco_mos,		12),
		%colsum(mco_comp,	mco_comp_mos,	12),
		%colsum(mco_noncomp,mco_noncomp_mos,12),
		%colsum(mco_pccm,	mco_pccm_mos,	12)
	from (select %MCO_CD 
				msis_id, submtg_state_cd
				 
		  from medicaid.Taf_demog_elig_mngd_care_20&yr.)

)by myrs;


quit;
