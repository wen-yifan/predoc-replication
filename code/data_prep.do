*==============================================================================
* data_prep.do -- Build analysis dataset from licensed raw data
*==============================================================================
* Reads raw CSMAR/Wind files from $RAWDATA/, cleans and merges them, and writes
* the analysis dataset to $WORK/ (e.g. 合并集2.dta, 中介效应.dta).
* Called by master.do Part A. Raw data are NOT distributed (see DATA.md).
*==============================================================================

include "$CODE/config.do"
cd "$WORK"



cd "$WORK"
clear
import delimited "$RAWDATA/董责险投保信息统计表.csv", stringcols(1)
rename symbol stkcd
replace enddate = substr(enddate,1,4)
rename enddate year
rename isinstmtliabilityins insured
replace insured = 0 if insured == 2
drop declaredate
//drop if year == "2006"
save "董责险投保信息.dta",replace

clear
import delimited "$RAWDATA/基本信息.csv", stringcols(1)
rename symbol stkcd
replace enddate = substr(enddate,1,4)
rename enddate year
replace listingdate = substr(listingdate,1,4)
destring listingdate year,replace
gen vati = year - listingdate
drop if vati<=1
keep stkcd year
tostring year,replace
//drop if year == "2006"
save "基本信息.dta",replace

clear
import delimited "$RAWDATA/个人高管减持.csv", stringcols(1)
drop stknme sthcnme
encode shcrsn,gen (selltype)
keep if selltype == 1|selltype ==5|selltype == 8|selltype == 10
replace shcrtio = shcrtio/1000
replace scdate = substr(scdate,1,4)
rename scdate year
keep if qostc<0
gen sell = 1
bysort stkcd year : egen sells=sum(qostc)
bysort stkcd year : egen sellratio=sum(shcrtio)
keep stkcd year sells sell sellratio
replace sells = -(sells)
duplicates drop
//drop if year == "2006"
//keep stkcd year manageholdshares manageravgsalary sell sells 
save "高管薪酬和持股信息.dta",replace

clear
import delimited "$RAWDATA/流通股数.csv", stringcols(1)
replace reptdt = substr(reptdt,1,4)
rename reptdt year
rename nshra stknum
save "stocknum.dta",replace
/*clear
import delimited "$RAWDATA/个人特征信息.csv", stringcols(1)
rename symbol stkcd
replace enddate = substr(enddate,1,4)
rename enddate year*/

clear
use "$RAWDATA/常用控制变量-已剔除未缩尾.dta"
//drop if year <2007
rename Symbol stkcd
tostring year,replace
save "控制变量.dta",replace


use "基本信息.dta",clear
merge 1:1 stkcd year using "stocknum.dta"
drop if _merge ==2
drop _merge
merge 1:1 stkcd year using "董责险投保信息.dta"
drop if _merge == 2
replace insured = 0 if insured ==.
drop _merge
merge 1:1 stkcd year using "控制变量.dta"
keep if _merge == 3
drop _merge
merge 1:1 stkcd year using "高管薪酬和持股信息.dta"
drop if _merge == 2
drop _merge

sort stkcd year
replace sells = 0 if sells == .
replace sell = 0 if sell == .
replace sellratio = 0 if sellratio == .
replace TOP1 = TOP1/100
replace Indep = Indep/100
save "合并集.dta",replace


//中介效应
//中介变量整理

//风险厌恶
//年收盘价
clear
import delimited "$RAWDATA/年收盘价.csv", stringcols(1)
rename trdynt year
rename yclsprc closeprice
tostring year,replace
save "年收盘价.dta",replace

//确定是否国资
clear
import delimited "$RAWDATA/股权性质.csv", stringcols(1)
rename symbol stkcd
replace enddate = substr(enddate,1,4)
rename enddate year
encode equitynature, generate(zf)
tab zf
gen gz = (zf == 2 | zf == 3 | zf == 4)
keep stkcd year gz
save "gz.dta",replace

//过度自信
//公司财务指标
clear
import delimited "$RAWDATA/总资产.csv", stringcols(1)
keep if substr(accper, length(accper)-4, 5) == "12-31"
keep if typrep == "A"
replace accper = substr(accper,1,4)
rename accper year
sort stkcd year
by stkcd: gen lag_a001000000 = a001000000[_n-1]
gen assetsgrowth = (a001000000-lag_a001000000)/lag_a001000000
keep stkcd year assetsgrowth
save "totalassets.dta",replace

clear
import delimited "$RAWDATA/营业收入.csv", stringcols(1)
keep if substr(accper, length(accper)-4, 5) == "12-31"
keep if typrep == "A"
replace accper = substr(accper,1,4)
rename accper year
sort stkcd year
by stkcd: gen lag_b001101000 = b001101000[_n-1]
gen salesgrowth = (b001101000-lag_b001101000)/lag_b001101000
keep stkcd year salesgrowth
save "salesgrowth.dta",replace

//前三薪酬占比

clear
import delimited "$RAWDATA/vip-董监高薪酬与持股.csv", stringcols(1)
rename symbol stkcd
keep if statisticalcaliber == 1
replace enddate = substr(enddate,1,4)
rename enddate year
gen overconfidence1 = top3sumsalary/sumsalary
keep stkcd year overconfidence1
save "前三相对薪酬.dta",replace
//合并数据
use "合并集.dta",clear
merge 1:1 stkcd year using "年收盘价.dta"
keep if _merge == 3
drop _merge

merge 1:1 stkcd year using "gz.dta"
keep if _merge == 3
drop _merge

merge 1:1 stkcd year using "totalassets.dta"
keep if _merge == 3
drop _merge

merge 1:1 stkcd year using "salesgrowth.dta"
keep if _merge == 3
drop _merge

merge 1:1 stkcd year using "前三相对薪酬.dta"
keep if _merge == 3
drop _merge
save "中介效应.dta",replace


*------------------------------------------------------------------------------
