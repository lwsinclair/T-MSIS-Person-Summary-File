## T-MSIS Person Summary File (PSF) Generation Code - Technical Documentation

The following programs are run in sequence as part of creating the Person Summary File:

-   1_create_elig.sas
    -   creates a table called *elig*
-   2_create_mco_mos.sas
    -   creates a table called *mco*
-   3_create_mdcd_amt.sas
    -   creates a table called *by_cbotos*
    -   creates a table called *by_clm_type*
-   4_combine_derived.sas
    -   creates a table called *psf_derived_table_20&yr* by joining *elig, mco, by_cbotos, and by_clm_type*
-   5_create_taf20YY.sas
    -   joins *psf_derived_table_20&y*r with original variables from TAF DE files to create the person summary file, taf20YY_psf.
