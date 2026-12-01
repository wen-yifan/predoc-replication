# Replication Package

**Paper:** *Does Directors' and Officers' Liability Insurance Reduce Opportunistic Insider Selling? Evidence from Executive Risk Preferences*

**Author:** Yifan Wen

This package contains the code and documentation needed to reproduce the empirical results in the accompanying writing sample (`../English/do_insider_selling.pdf`).

---

## Contents

```
replication/
├── README.md              This file
├── DATA.md                Data sources, license notes, and file inventory
├── code/
│   ├── config.do          Path configuration -- THE ONLY FILE TO EDIT
│   ├── master.do          Master launcher: run this file
│   ├── data_prep.do       Step 1: build analysis data from raw files
│   ├── analysis.do        Step 2: all regressions, exports Tables 2-12
│   └── auxiliary/         Exploratory and superseded scripts (archived)
├── data/
│   ├── raw/               Place licensed raw data here (NOT distributed)
│   └── processed/         Generated intermediate .dta files (not distributed)
└── output/
    ├── tables/            Regression tables exported by Stata
    └── logs/              Replication log
```

---

## How to run

1. **Set paths.** Open `code/config.do` and set `global ROOT` to the folder containing this package. All other paths are derived automatically.

2. **Install Stata packages.** The analysis requires Stata 15+ and several user-written commands. Install them from Stata's command window:

   ```stata
   ssc install reghdfe
   ssc install ftools
   ssc install outreg2
   ssc install psmatch2
   ssc install ivreg2
   ssc install winsor2
   ssc install chowtest
   ssc install tvdiff
   ```

3. **Obtain the data.** The raw data are licensed CSMAR and Wind datasets and are **not included** in this package. See `DATA.md` for the complete file list and how to obtain them. Place the raw files in `data/raw/`.

4. **Run.** In Stata, open and run `code/master.do`:

   ```stata
   do "code/master.do"
   ```

   Inside `master.do`, uncomment the `do "$CODE/data_prep.do"` line to rebuild the processed dataset from raw files on a fresh machine. `analysis.do` then runs all regressions and writes the tables to `output/tables/`.

---

## What each script does

| Script | Purpose | Outputs |
|--------|---------|---------|
| `config.do` | Defines global paths (`$RAWDATA`, `$WORK`, `$TABLES`); only file requiring user edits | -- |
| `data_prep.do` | Imports raw CSMAR/Wind files, cleans variables, merges into firm-year panel | `data/processed/*.dta` |
| `analysis.do` | Runs descriptive statistics, baseline regressions, PSM, IV (2SLS/GMM/LIML), robustness, mediation, and heterogeneity analyses | Tables in `output/tables/` |
| `master.do` | Launches the full pipeline and writes a log | `output/logs/replication.log` |

`analysis.do` is organized into six labeled sections, each mapped to the corresponding table(s) in the paper:

1. Main regression (Table 4)
2. Propensity score matching (Table 5)
3. Instrumental variables (Table 7)
4. Robustness checks (Table 8)
5. Mediation: risk preferences (Table 9)
6. Further analysis (Tables 10--12)

---

## Data and governance notes

- The study uses Chinese A-share listed firms over 2007--2022 (final N = 43,948 firm-year observations).
- **All raw data are proprietary** (CSMAR / Wind) and subject to their licensing agreements. They are deliberately excluded from this package. Users must obtain equivalent data through their own institutional subscriptions.
- Continuous variables are winsorized at the 1st and 99th percentiles; standard errors are heteroskedasticity-robust; all regressions include year-by-industry interactive fixed effects.
- The original working scripts are archived in `code/auxiliary/` for transparency. They retain their original hardcoded paths and are not part of the main replication path.

---

## Correspondence to the paper

The `output/tables/` folder contains the original `outreg2` outputs from the author's working directory, retained under their original file names. File names are in Chinese (e.g., `主回归.xlsx` = baseline regression, `PSM.xlsx` = propensity score matching, `工具变量.xlsx` = instrumental variables, `medi.xlsx` = mediation, `稳健.xlsx` = robustness, `异质性.xlsx` = heterogeneity). Note that these files use Excel 2003 XML Spreadsheet format despite the `.xlsx` extension (this is how Stata's `outreg2 ... excel` writes output); they open normally in Excel.

Re-running `analysis.do` regenerates these tables from the processed data. The script is divided into six labeled sections that map to the paper's tables as follows: descriptive statistics and univariate tests are produced during data preparation; Section 1 → Table 4, Section 2 → Tables 5--6, Section 3 → Table 7, Section 4 → Table 8, Section 5 → Table 9, Section 6 → Tables 10--12.
