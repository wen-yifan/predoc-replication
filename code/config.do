*==============================================================================
* config.do -- Path configuration (THE ONLY FILE TO EDIT)
*==============================================================================
* Project: D&O Liability Insurance and Opportunistic Insider Selling
* Author: Yifan Wen
*
* INSTRUCTIONS
*   1. Set ROOT below to the directory containing this replication package.
*   2. Place the required raw data files (see DATA.md) in data/raw/.
*   3. Run master.do from Stata.
*
* NOTE: The raw data are licensed CSMAR/Wind data and are NOT distributed
*       with this package. You must obtain them from your own subscription.
*==============================================================================

* --- Edit this line only -----------------------------------------------------
global ROOT "C:/Users/13040/Desktop/PhD申请/predoc/Writing Sample/replication"
*------------------------------------------------------------------------------

* Derived paths (do not edit)
global CODE    "$ROOT/code"
global RAWDATA "$ROOT/data/raw"
global WORK    "$ROOT/data/processed"
global OUTPUT  "$ROOT/output"
global TABLES  "$ROOT/output/tables"
global LOGS    "$ROOT/output/logs"

* Create output directories if missing
capture mkdir "$WORK"
capture mkdir "$OUTPUT"
capture mkdir "$TABLES"
capture mkdir "$LOGS"

display "Root directory: $ROOT"
display "Raw data:       $RAWDATA"
display "Output tables:  $TABLES"
