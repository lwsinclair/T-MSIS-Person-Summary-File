/* ------------------------------------------------------------------ */
/* Bundle t002 - full and partial months of coverage + full_bene flag  */
/*                                                                     */
/* The %full_mos and %part_mos macros below are taken verbatim from    */
/* 1_create_elig.sas in this repository, along with the full_bene      */
/* derivation that combines them. In the original program they count   */
/* a beneficiary's full-benefit and partial-benefit months from the    */
/* monthly RSTRCTD_BNFTS_CD_<m> and SSDI_IND_<m> codes.                */
/*                                                                     */
/* Here the macros run natively in PROC SQL against a small sample of  */
/* mock TAF DE rows. The macro bodies are unchanged; only the data     */
/* source (mock DATALINES instead of medicaid.Taf_demog_elig_*) and    */
/* the surrounding SELECT are adapted for a standalone run.            */
/* ------------------------------------------------------------------ */

/* --- macros reproduced verbatim from 1_create_elig.sas --- */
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

/* --- sample of mock TAF DE rows (stand-in for medicaid.Taf_demog_elig_*) --- */
data elig_in;
  length msis_id $8
    RSTRCTD_BNFTS_CD_1 RSTRCTD_BNFTS_CD_2 RSTRCTD_BNFTS_CD_3 RSTRCTD_BNFTS_CD_4
    RSTRCTD_BNFTS_CD_5 RSTRCTD_BNFTS_CD_6 RSTRCTD_BNFTS_CD_7 RSTRCTD_BNFTS_CD_8
    RSTRCTD_BNFTS_CD_9 RSTRCTD_BNFTS_CD_10 RSTRCTD_BNFTS_CD_11 RSTRCTD_BNFTS_CD_12 $1
    SSDI_IND_1 SSDI_IND_2 SSDI_IND_3 SSDI_IND_4 SSDI_IND_5 SSDI_IND_6
    SSDI_IND_7 SSDI_IND_8 SSDI_IND_9 SSDI_IND_10 SSDI_IND_11 SSDI_IND_12 $1;
  input msis_id $
    RSTRCTD_BNFTS_CD_1-RSTRCTD_BNFTS_CD_12
    SSDI_IND_1-SSDI_IND_12;
  datalines;
P001 1 1 1 4 7 A B D 2 3 5 6 0 0 0 0 0 0 0 0 0 0 0 0
P002 2 3 5 6 C 0 0 0 0 0 0 0 1 1 0 0 0 0 0 0 0 0 0 0
P003 1 1 1 1 1 1 1 1 1 1 1 1 0 0 0 0 0 0 0 0 0 0 0 0
P004 1 1 1 1 1 1 0 0 0 0 0 0 0 0 0 0 0 0 1 1 1 1 1 1
;
run;

/* --- full_mos / part_mos / full_bene SELECT (mirrors 1_create_elig.sas) --- */
proc sql;
  create table elig as
  select msis_id,
         %full_mos ,
         %part_mos ,
         case when calculated full_mos > 0 and calculated part_mos = 0 then '1' else '0' end as full_bene
  from elig_in;
quit;

proc print data=elig; run;
