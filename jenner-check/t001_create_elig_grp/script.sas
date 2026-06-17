/* ------------------------------------------------------------------ */
/* Bundle t001 - eligibility group classification                      */
/*                                                                     */
/* The %create_elig_grp macro below is taken verbatim from             */
/* 1_create_elig.sas in this repository. In the original program it    */
/* generates the CASE expressions that the PSF pipeline passes through */
/* to Redshift to build the monthly elig_grp_<m> derived variables.    */
/*                                                                     */
/* Here it runs natively in PROC SQL against a small sample of mock    */
/* TAF Demographic & Eligibility (DE) rows so the classification logic */
/* can be exercised on its own. The macro body is unchanged; only the  */
/* data source (mock DATALINES instead of medicaid.Taf_demog_elig_*)   */
/* and the surrounding SELECT are adapted for a standalone run.        */
/* ------------------------------------------------------------------ */

/* --- macro reproduced verbatim from 1_create_elig.sas --- */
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
	end as elig_grp_&m
	%if &n < 13 %then , ;

%end; /*end of n loop*/

%mend;

/* --- sample of mock TAF DE rows (stand-in for medicaid.Taf_demog_elig_base_20&yr.) --- */
data demog;
  length msis_id $8
    ELGBLTY_GRP_CD_1 ELGBLTY_GRP_CD_2 ELGBLTY_GRP_CD_3 ELGBLTY_GRP_CD_4 ELGBLTY_GRP_CD_5
    ELGBLTY_GRP_CD_6 ELGBLTY_GRP_CD_7 ELGBLTY_GRP_CD_8 ELGBLTY_GRP_CD_9 ELGBLTY_GRP_CD_10
    ELGBLTY_GRP_CD_11 ELGBLTY_GRP_CD_12 ELGBLTY_GRP_CD_ltst
    CHIP_CD_1 CHIP_CD_2 CHIP_CD_3 CHIP_CD_4 CHIP_CD_5 CHIP_CD_6 CHIP_CD_7 CHIP_CD_8
    CHIP_CD_9 CHIP_CD_10 CHIP_CD_11 CHIP_CD_12 CHIP_CD_ltst $2;
  input msis_id $ age
    ELGBLTY_GRP_CD_1-ELGBLTY_GRP_CD_12 ELGBLTY_GRP_CD_ltst
    CHIP_CD_1-CHIP_CD_12 CHIP_CD_ltst;
  datalines;
P001 45 01 01 01 01 01 01 01 01 01 01 01 01 01 . . . . . . . . . . . . .
P002 12 06 06 06 06 06 06 06 06 06 06 06 06 06 . . . . . . . . . . . . .
P003 70 11 11 11 11 11 11 11 11 11 11 11 11 11 . . . . . . . . . . . . .
P004 30 61 61 61 61 61 61 61 61 61 61 61 61 61 . . . . . . . . . . . . .
P005 16 35 35 35 35 35 35 35 35 35 35 35 35 35 . . . . . . . . . . . . .
P006 50 24 24 24 24 24 24 24 24 24 24 24 24 24 . . . . . . . . . . . . .
P007 72 72 72 72 72 72 72 72 72 72 72 72 72 72 . . . . . . . . . . . . .
;
run;

/* --- classification SELECT (mirrors the inner SELECT of 1_create_elig.sas) --- */
proc sql;
  create table elig as
  select msis_id, age,
         %create_elig_grp
  from demog;
quit;

proc print data=elig;
  var msis_id age elig_grp_1 elig_grp_ltst;
run;
