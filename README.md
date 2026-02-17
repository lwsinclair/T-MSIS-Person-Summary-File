## T-MSIS Person Summary File (PSF) Generation Code

The code in this repository generates a Transformed Medicaid Statistical Information System (T-MSIS) Person Summary File (PSF). T-MSIS PSF is a beneficiary level file used in developing CBO's baseline projections of Medicaid beneficiaries’ health care spending and estimating the budgetary effects of policy proposals that would affect Medicaid spending in the future.

There are 2 types of variables in the PSF: original and derived. Original variables are directly from the T-MSIS Analytic File (TAF) Demographic and Eligibility (DE) files (<https://resdac.org/TAF-data-quality-resources/TAFTechDoc-DEF>). They are listed in the 'Enrollment' tab of "T-MSIS PSF Project Requirements.xlsx" and flagged in "record-layout-taf-demographic-eligibility-PSF.xlsx". Derived variables summarize information on eligibility and spending at the person-year level, and are constructed using the data from TAF DE or TAF claims files (<https://resdac.org/TAF-data-quality-resources/TAFTechDoc-CF>). They are listed in the 'Derived' tab of "T-MSIS PSF Project Requirements.xlsx".

## Prerequisites

The SAS code in this repository contains explicit pass-through SQL that passes the processing steps to an AWS (Amazon Web Services) Redshift environment. The code requires that the user have permission to access to a set of T-MSIS Analytic Files and maintain those files in the Redshift environment. The code in this repository will not function outside of that environment. This codebase is released publicly as part of CBO's transparency efforts and may not be run by most readers due to limitations in their data access or computing environment.

## Getting the code

If you're familiar with git bash and want to work from the command line, you can use this command:

```         
git clone https://github.com/US-CBO/T-MSIS-Person-Summry-File-Generation-Code.git
```

If you have a GitHub account, you can instead fork a copy of the repo first to your own GitHub account and then clone it to your computer.

If you don't have git installed on your computer, you can download a zipped file containing the entire repo and then unzip it.

## **Acknowledgements**

The PSF generation code was developed by CBO analysts Alice Burns (formerly of CBO), Robert Stewart, Noelia Duchovny and Ru Ding. It is maintained by Ru Ding. Romain Parsad reviewed the code for this project.

## **Contact**

For questions regarding the code or documentation, contact CBO's Office of Communications at:

`📧 communications@cbo.gov`

CBO will respond to inquiries as its workload permits.
