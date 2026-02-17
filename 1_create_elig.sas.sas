
%macro create_elig_grp;

%do n = 1 %to 13;

	%if &n = 13 %then %let m= ltst;
				%else %let m= %sysfunc(putn(&n, z2));

	case when ( ELGBLTY_GRP_CD_&m  in ('61','62','63','64','65','66','67','68')  or CHIP_CD_&m in ('3','4'))
			then 'S'
		when ( CHIP_CD_&m ='2')
			then 'M'
		when (	(ELGBLTY_GRP_CD_&m in ('35', '36') and age > 18 ) or 
				(ELGBLTY_GRP_CD_&m in ('01','02','03','04','05','09','27','32','33','34','53','56','69','70','71','73','74','75')))
			then 'A'
		when (	(ELGBLTY_GRP_CD_&m in ('35','36') and age <= 18 ) or 
				(ELGBLTY_GRP_CD_&m in ('06','07','08','28','29','30','31','54','55'))) 
			then 'C'
		when ( (ELGBLTY_GRP_CD_&m between '11' and '23' or 
				ELGBLTY_GRP_CD_&m between '37' and '47' or 
				ELGBLTY_GRP_CD_&m in ('25','26','51','52','59','60') ) and age >= 65) 
			then 'O'
		when ( (ELGBLTY_GRP_CD_&m between '11' and '23' or 
				ELGBLTY_GRP_CD_&m between '37' and '47' or 
				ELGBLTY_GRP_CD_&m in ('25','26','51','52','59','60') ) and age < 65) or 
			 ( ELGBLTY_GRP_CD_&m  in ('24','45','48','49','50')) 
			then 'D'
		when (	ELGBLTY_GRP_CD_&m ='72' ) 
			then 'N'
		else ' '
	end as elig_grp_&m ,
	

	case when 								age > 64 				 then 'O'
		 when elig_grp_&m  in ('A','N') and age < 19 				 then 'C'
		 when elig_grp_&m  in ('C') 	and age > 21 				 then 'A'
		 when elig_grp_&m  in ('S','M') and age > 18 and sex_cd ='M' then 'A' 
																	 else elig_grp_&m
	end as elig_grp_rec_&m,

%end; /*end of n loop*/

%mend;

%macro full_mos;
%do n = 1 %to 12;
%let m= %sysfunc(putn(&n, z2));

	case when RSTRCTD_BNFTS_CD_&m. in ('1','4','7','A','B','D') then 1 else 0 end
	%if &n < 12 %then + ;

%end;

as full_mos

%mend;


%macro part_mos;
%do n = 1 %to 12;
%let m= %sysfunc(putn(&n, z2));

	case when RSTRCTD_BNFTS_CD_&m. in ('1','4','7','A','B','D') then 0
		 when RSTRCTD_BNFTS_CD_&m. in ('2','3','5','6','C') or SSDI_IND_&m.='1' then 1 else 0 end
	%if &n < 12 %then + ;

%end;

as part_mos

%mend;


proc sql;
&connect_to_myrs; 

execute(

create table elig as
select *,
		case when full_mos > 0 and part_mos = 0 then '1' else '0' end as full_bene
from
	(
	select  d.msis_id, d.submtg_state_cd,age,
			%create_elig_grp
			%full_mos ,
			%part_mos 
	from 
		(select msis_id, submtg_state_cd, SSDI_IND_01	,
									SSDI_IND_02	,
									SSDI_IND_03	,
									SSDI_IND_04	,
									SSDI_IND_05	,
									SSDI_IND_06	,
									SSDI_IND_07	,
									SSDI_IND_08	,
									SSDI_IND_09	,
									SSDI_IND_10	,
									SSDI_IND_11	,
									SSDI_IND_12	
		 from medicaid.Taf_demog_elig_disability_20&yr.) 		e
			right join
		(select msis_id, submtg_state_cd, RSTRCTD_BNFTS_CD_01	,
									RSTRCTD_BNFTS_CD_02	,
									RSTRCTD_BNFTS_CD_03	,
									RSTRCTD_BNFTS_CD_04	,
									RSTRCTD_BNFTS_CD_05	,
									RSTRCTD_BNFTS_CD_06	,
									RSTRCTD_BNFTS_CD_07	,
									RSTRCTD_BNFTS_CD_08	,
									RSTRCTD_BNFTS_CD_09	,
									RSTRCTD_BNFTS_CD_10	,
									RSTRCTD_BNFTS_CD_11	,
									RSTRCTD_BNFTS_CD_12	,
									ELGBLTY_GRP_CD_01	,
									ELGBLTY_GRP_CD_02	,
									ELGBLTY_GRP_CD_03	,
									ELGBLTY_GRP_CD_04	,
									ELGBLTY_GRP_CD_05	,
									ELGBLTY_GRP_CD_06	,
									ELGBLTY_GRP_CD_07	,
									ELGBLTY_GRP_CD_08	,
									ELGBLTY_GRP_CD_09	,
									ELGBLTY_GRP_CD_10	,
									ELGBLTY_GRP_CD_11	,
									ELGBLTY_GRP_CD_12	,
									ELGBLTY_GRP_CD_ltst	,
									CHIP_CD_01	,
									CHIP_CD_02	,
									CHIP_CD_03	,
									CHIP_CD_04	,
									CHIP_CD_05	,
									CHIP_CD_06	,
									CHIP_CD_07	,
									CHIP_CD_08	,
									CHIP_CD_09	,
									CHIP_CD_10	,
									CHIP_CD_11	,
									CHIP_CD_12	,
									CHIP_CD_ltst	,
									age	, sex_cd
		from medicaid.Taf_demog_elig_base_20&yr.) 			d
			on e.msis_id = d.msis_id and e.submtg_state_cd = d.submtg_state_cd
	)

)by myrs; 

/* 26 min */

quit;


