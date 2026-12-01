*==============================================================================
* master.do -- MASTER LAUNCHER
*==============================================================================
* D&O Liability Insurance and Opportunistic Insider Selling
* Yifan Wen
*
* Run this file to reproduce all analysis in do_insider_selling.pdf.
*
* BEFORE RUNNING:
*   1. Edit config.do: set $ROOT to this package's directory.
*   2. Obtain the licensed CSMAR/Wind raw data listed in DATA.md and place
*      the files in data/raw/ (NOT distributed with this package).
*   3. Install required Stata user commands (see config.do header).
*
* WHAT THIS SCRIPT DOES:
*   Part A  - Build analysis dataset from raw data (data_prep.do)
*   Part B  - Run all regressions and export tables (analysis.do)
*   All tables are written to output/tables/.
*==============================================================================

clear all
set more off
capture log close

include "$CODE/config.do"

log using "$LOGS/replication.log", replace text

display "=============================================="
display " Replication: D&O Insurance and Insider Selling"
display "=============================================="

* --- Part A: Data preparation (raw -> processed) -----------------------------
* Uncomment the next line to rebuild processed data from raw licensed files.
* (Pre-built processed .dta files are not distributed, so first-time users
*  must run this step after placing raw data in data/raw/.)
* do "$CODE/data_prep.do"

* --- Part B: Main analysis and table generation ------------------------------
do "$CODE/analysis.do"

display "=============================================="
display " DONE. Outputs in: $TABLES"
display "=============================================="

log close
