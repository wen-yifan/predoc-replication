cd "D:\论文\论文甲\数据1"
clear
import delimited "D:\论文\论文甲\数据1\董责险投保信息统计表.csv", stringcols(1)
rename symbol stkcd
replace enddate = substr(enddate,1,4)
rename enddate year
rename isinstmtliabilityins insured
replace insured = 0 if insured == 2
drop declaredate
//drop if year == "2006"
save "董责险投保信息.dta",replace

clear
import delimited "D:\论文\论文甲\数据1\薪酬及持股统计.csv", stringcols(1)
rename symbol stkcd
replace enddate = substr(enddate,1,4)
rename enddate year
drop if statisticalcaliber == 2
drop statisticalcaliber
gen manageravgsalary = managesumsalary/managernumber
gen avgsalary = sumsalary/totalnumber

//drop if year == "2006"
//keep stkcd year manageholdshares manageravgsalary sell sells 
save "高管薪酬和持股信息.dta",replace

clear
import delimited "D:\论文\论文甲\数据1\流通股数.csv", stringcols(1)
replace reptdt = substr(reptdt,1,4)
rename reptdt year
rename nshra stknum
save "stocknum.dta",replace

/*clear
import delimited "D:\论文\论文1\数据1\个人特征信息.csv", stringcols(1)
rename symbol stkcd
replace enddate = substr(enddate,1,4)
rename enddate year*/

clear
use "D:\论文\论文甲\数据1\常用控制变量-已剔除未缩尾.dta"
//drop if year <2007
rename Symbol stkcd
tostring year,replace
save "控制变量.dta",replace

use "高管薪酬和持股信息.dta",clear
merge 1:1 stkcd year using "董责险投保信息.dta"
keep if _merge == 3
drop _merge
merge 1:1 stkcd year using "控制变量.dta"
drop if _merge == 2
drop _merge
merge 1:1 stkcd year using "stocknum.dta"
drop if _merge == 2
drop _merge
sort stkcd year
* 计算每个行业的manageholdshares中位数
bysort Industry1: egen median_holdshares = median(manageholdshares)

* 用每个行业的中位数填充manageholdshares的缺失值
replace manageholdshares = median_holdshares if missing(manageholdshares)
sort stkcd year
by stkcd: gen lag_manageholdshares = manageholdshares[_n-1]
gen sell = cond(manageholdshares < lag_manageholdshares, 1, 0)
gen sells = -(manageholdshares - lag_manageholdshares)
replace sells = 0 if sell == 0
drop if year == "2006"
replace TOP1 = TOP1/100
replace Indep = Indep/100
save "合并集.dta",replace




//中介效应
//中介变量整理

//风险厌恶
//年收盘价
clear
import delimited "D:\论文\论文甲\数据1\年收盘价.csv", stringcols(1)
rename trdynt year
rename yclsprc closeprice
tostring year,replace
save "年收盘价.dta",replace

//确定是否国资
clear
import delimited "D:\论文\论文甲\数据1\股权性质.csv", stringcols(1)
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
import delimited "D:\论文\论文甲\数据1\总资产.csv", stringcols(1)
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
import delimited "D:\论文\论文甲\数据1\营业收入.csv", stringcols(1)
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
import delimited "D:\论文\论文甲\数据1\vip-董监高薪酬与持股.csv", stringcols(1)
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

//主回归
use "合并集.dta",clear
*ssc install reghdfe, replace
*ssc install ftools, replace
*ssc install winsor2
replace sells = sells/stknum
//数据预处理
// 定义需要填充缺失值的变量列表
local vars sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge
// 使用foreach循环遍历每个变量
foreach var of local vars {
    // 计算当前变量的均值，忽略缺失值
    sum `var', mean
    // 使用计算出的均值填充当前变量的缺失值
    replace `var' = r(mean) if missing(`var')
}


//缩尾
// 定义变量列表
local vars sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge

// 对每个变量进行1%到99%的缩尾处理
foreach var of local vars {
    // 使用winsor2命令对当前变量进行缩尾，并生成新的缩尾变量
    winsor2 `var',replace cuts(1 99)
}
save "合并集.dta",replace

*描述性统计
use "合并集.dta",replace
summarize sells sell insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge
*单变量检验
. ttest sells, by(insured)
. ttest Growth, by(insured)
. ttest Liquid, by(insured)
. ttest ROE, by(insured)
. ttest Size, by(insured)
. ttest FIXED, by(insured)
. ttest Lev, by(insured)
. ttest TOP1, by(insured)
. ttest Indep, by(insured)
. ttest TobinQ, by(insured)
. ttest Board, by(insured)
. ttest FirmAge, by(insured)

//主回归
est clear
use "合并集.dta",clear
encode Industry1,gen (Industrycode)
drop Industry1
gen Industry1 = Industrycode
destring year,replace
reghdfe sells insured, absorb(Industry1#year) vce(r)
est store m1
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge , absorb(Industry1#year) vce(r) 
est store m2
outreg2 [m1 m2] using 主回归.xlsx, tstat excel replace dec(3)
save "合并集",replace

//内生性讨论

*PSM-OLS
use "合并集.dta",clear
gen ranorder = runiform()
sort ranorder
//逐步回归
stepwise,pr(0.05):logit insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge
global xx Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge
//1：1
psmatch2 insured $xx,out(sells) logit neighbor(1) common caliper(0.05) ties
pstest $xx, both graph
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge if _weight!=., absorb(Industry1#year) vce(r) 
est store m3
//1:2
psmatch2 insured $xx, out(sells) logit neighbor(2) common caliper(0.05) ties
pstest $xx, both graph
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge if _weight!=., absorb(Industry1#year) vce(r) 
est store m4
//核匹配
psmatch2 insured $xx, out(sells) logit kernel
pstest $xx, both graph
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge if _weight!=., absorb(Industry1#year) vce(r) 
est store m5
//半径匹配
psmatch2 insured $xx, out(sells) logit caliper(0.05) common
pstest $xx, both graph
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge if _weight!=., absorb(Industry1#year) vce(r) 
est store m6

outreg2 [m3 m4 m5 m6] using PSM.xlsx, tstat excel replace dec(3)



*工具变量
//数据整理
clear
import delimited "D:\论文\论文甲\数据1\外资.csv", stringcols(1)
rename symbol stkcd
replace enddate = substr(enddate,1,4)
rename enddate year
sort stkcd year
by stkcd: carryforward equitynature, replace
encode equitynature, generate(gq)
tab gq
gen wz = (gq == 5)
keep stkcd year wz
save "wz.dta",replace
//合并数据
use "合并集.dta",clear
merge 1:1 stkcd year using "wz.dta"
keep if _merge ==3
drop _merge
destring year,replace
// 计算每个行业的董责险投保均值
bysort Industry1: egen industry_insured = mean(insured)
list Industry1 industry_insured in 1/10
sort stkcd year
//工具变量回归
* 2SLS
est clear
ivreghdfe sells Growth Liquid ROE Size Lev TOP1 Indep TobinQ Board FirmAge (insured = industry_insured wz), absorb(year) first savefirst savefp(f1) cluster(stkcd)
estimates restore f1insured
outreg2 using iv.xlsx,replace se dec(3) tstat nocons e(widstat idstat idp j jp)
ivreghdfe sells Growth Liquid ROE Size Lev TOP1 Indep TobinQ Board FirmAge (insured = industry_insured wz), absorb(year) r first savefirst savefp(f1) cluster(stkcd)
est store iv1
outreg2 using iv.xlsx,append se dec(3) tstat nocons e(widstat idstat idp j jp)
* GMM
ivreghdfe sells Growth Liquid ROE Size Lev TOP1 Indep TobinQ Board FirmAge (insured = industry_insured wz), absorb(year) r first savefirst savefp(f2) cluster(stkcd) gmm2s
estimates restore f2insured
outreg2 using iv.xlsx,append se dec(3)  tstat nocons e(widstat idstat idp j jp)
ivreghdfe sells Growth Liquid ROE Size Lev TOP1 Indep TobinQ Board FirmAge (insured = industry_insured wz), absorb(year) r first savefirst savefp(f1) cluster(stkcd) gmm2s
est store iv2
outreg2 using iv.xlsx,append se dec(3) tstat nocons e(widstat idstat idp j jp)
* LIML
ivreghdfe sells Growth Liquid ROE Size Lev TOP1 Indep TobinQ Board FirmAge (insured = industry_insured wz), absorb(year) r first savefirst savefp(f3) cluster(stkcd) liml
estimates restore f3insured
outreg2 using iv.xlsx,append se dec(3) nocons e(widstat idstat idp j jp)
ivreghdfe sells Growth Liquid ROE Size Lev TOP1 Indep TobinQ Board FirmAge (insured = industry_insured wz), absorb(year) r first savefirst savefp(f3) cluster(stkcd) liml
est store iv3
outreg2 using iv.xlsx,append se dec(3) tstat nocons e(widstat idstat idp j jp)


*滞后解释变量
use "合并集.dta",clear
encode stkcd , gen(stkcode)s
destring year,replace
xtset stkcode year
gen l_insured = L.insured
gen l_Growth = L.Growth
gen l_Liquid = L.Liquid
gen l_ROE = L.ROE
gen l_Size = L.Size
gen l_FIXED = L.FIXED
gen l_Lev = L.Lev
gen l_TOP1 = L.TOP1
gen l_Indep = L.Indep
gen l_TobinQ = L.TobinQ
gen l_Board = L.Board
gen l_FirmAge = L.FirmAge

reghdfe sells l_insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge , absorb(Industry1#year) vce(r) 
est store m8

reghdfe sells l_insured l_Growth l_Liquid l_ROE l_Size l_FIXED l_Lev l_TOP1 l_Indep l_TobinQ l_Board l_FirmAge , absorb(Industry1#year) vce(r) 
est store m9
outreg2 [m8 m9] using 滞后解释变量.xlsx, tstat excel replace dec(3)


//稳健性
*替换变量
use "合并集.dta",clear
reghdfe sell insured , absorb(Industry1#year) vce(r) 
est store reg1
reghdfe sell insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge , absorb(Industry1#year) vce(r) 
est store reg2
outreg2 [reg1 reg2] using 稳健.xlsx,replace se dec(3)
*子样本
//筛选子样本
use "合并集.dta",clear
encode stkcd , gen(stkcode)
destring year,replace
egen min_year = min(year), by(stkcd)
egen max_year = max(year), by(stkcd)
gen years_active = max_year - min_year + 1
gen longterm = years_active >= 3
keep if longterm == 1
reghdfe sells insured , absorb(Industry1#year) vce(r)
est store reg3
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge , absorb(Industry1#year) vce(r)
est store reg4
outreg2 [reg3 reg4] using 稳健.xlsx, tstat append se dec(3)
//中介效应回归
//构建变量
use "中介效应.dta",clear
gen RAI = (manageholdshares * closeprice) /(manageravgsalary+(manageholdshares * closeprice))
sum RAI
replace sells = sells/stknum
//数据预处理
// 定义需要填充缺失值的变量列表
local vars sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge
// 使用foreach循环遍历每个变量
foreach var of local vars {
    // 计算当前变量的均值，忽略缺失值
    sum `var', mean
    // 使用计算出的均值填充当前变量的缺失值
    replace `var' = r(mean) if missing(`var')
}


//缩尾
// 定义变量列表
local vars sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge

// 对每个变量进行1%到99%的缩尾处理
foreach var of local vars {
    // 使用winsor2命令对当前变量进行缩尾，并生成新的缩尾变量
    winsor2 `var',replace cuts(1 99)
}
//空缺值填充
egen median_rai = median(RAI)
replace RAI = median_rai if missing(RAI)
drop median_rai
//求残差
regress assetsgrowth salesgrowth
predict cancha, resid
//空缺值填充
egen median_cancha = median(cancha)
replace cancha = median_cancha if missing(RAI)
drop median_cancha
//生成行业平均残差
egen median_cancha = median(cancha), by(Industry1)
//生成confidence2
gen overconfidence2 = (cancha - median_cancha > 0)
gen RAI_overconfidence2 = RAI * overconfidence2
encode Industry1,gen (Industrycode)
drop Industry1
gen Industry1 = Industrycode
destring year,replace

//中介效应回归分析
* 第零步：自变量对因变量的总效应
reghdfe sells insured Liquid Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, ///
absorb(Industry1#year) vce(r)
est store TotalEffect
outreg2 using medi.xlsx, replace se dec(3) tstat nocons

*第一步
reghdfe RAI insured  Liquid  Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, ///
absorb(Industry1#year) vce(r)
est store M1
outreg2 using medi.xlsx, append se  dec(3) tstat nocons

reghdfe overconfidence2 insured  Liquid  Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, ///
absorb(Industry1#year) vce(r)
est store M2
outreg2 using medi.xlsx, append se  dec(3) tstat nocons

*第二步
reghdfe sells insured RAI overconfidence2 RAI_overconfidence2  Liquid  Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, ///
absorb(Industry1#year) vce(r)
est store medi
outreg2 using medi.xlsx, append se dec(3) tstat nocons
* Bootstrap配置，重复500次抽样
bootstrap a=_b[insured] b=_b[RAI] c=_b[overconfidence2] d =_b[RAI_overconfidence2], reps(500) nodots: ///
reghdfe sells insured RAI overconfidence2 RAI_overconfidence2  Liquid  Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, ///
absorb(Industry1#year) vce(r)


//psm+did

* 加载数据
use "合并集.dta", clear

destring year,replace
global xx Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge
bysort stkcd :egen ever_insured = max(insured)
gen treated = (ever_insured == 1)
* 对每个stkcd标记第一次购买董责险的年份
bysort stkcd: egen first_insured_year = min(cond(insured == 1, year, .))
gen pre_insured_year = first_insured_year - 1
drop if first_insured_year == 2007

*keep if treated == 1 & year == pre_insured_year
save "part1.dta", replace
//
use "合并集.dta", clear
destring year,replace
global xx Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge
bysort stkcd :egen ever_insured = max(insured)
gen treated = (ever_insured == 1)
* 对每个stkcd标记第一次购买董责险的年份
bysort stkcd: egen first_insured_year = min(cond(insured == 1, year, .))
gen pre_insured_year = first_insured_year - 1
drop if first_insured_year == 2007
keep if treated == 0
save "part2.dta", replace
//合并
* 加载第一部分数据
use "part1.dta", clear

* 将第二部分数据追加到当前数据集
append using "part2.dta"

save matched_all.dta,replace

use "part1.dta",clear
foreach y of numlist 2007/2022 {
    preserve
    keep if year == `y'
    count
    display "Year `y' has `r(N)' observations"
    if `r(N)' > 0 {
        * 执行倾向得分模型
        probit treated $xx
        predict pscore if e(sample), pr
        
        * 执行匹配
        psmatch2 treated, neighbor(1) pscore(pscore) caliper(0.05) common noreplacement
        
		     * 保存匹配后的数据
        save "matched_`y'.dta", replace
    }
    restore
}

save matched_all.dta,replace

* 合并匹配的数据集
use matched_2007.dta,clear
append using matched_2008.dta
append using matched_2009.dta
append using matched_2010.dta
append using matched_2011.dta
append using matched_2012.dta
append using matched_2013.dta
append using matched_2014.dta
append using matched_2015.dta
append using matched_2016.dta
append using matched_2017.dta
append using matched_2018.dta
append using matched_2019.dta
append using matched_2020.dta
append using matched_2021.dta
append using matched_2022.dta
save matched.dta, replace

//
use "matched.dta",clear
*gen keep_post = (treated == 1 & year == pre_insured_year )|(treated == 1 & year == pre_insured_year + 1)|(treated == 1 & year == pre_insured_year + 2 )
keep if _n1 != .
tostring year , replace
tostring _id , replace
tostring _n1, replace
tostring pre_insured_year , replace
gen new_id = year + "_" + _id
gen new_n1 = year + "_" + _n1
* 生成实验组的截面数据
keep stkcd treated new_id new_n1 pre_insured_year year
keep if treated == 1
bysort stkcd : keep if year == pre_insured_year //保留了实验组购买保险前一年数据
drop new_id
drop treated
drop stkcd
rename new_n1 new_id
rename pre_insured_year new_insured_year
save "截面数据1.dta", replace

use "matched.dta",clear
tostring year , replace
tostring _id , replace
tostring _n1, replace
tostring pre_insured_year , replace
gen new_id = year + "_" + _id
gen new_n1 = year + "_" + _n1
merge 1:1 new_id using "截面数据1.dta"
keep if _merge == 3
keep stkcd new_insured_year
* 按 stkcd 对 new_insured_year 进行排序
gsort stkcd new_insured_year
* 为每个 stkcd 内的 new_insured_year 生成一个局部唯一标识符
by stkcd: gen year_id = _n
* 将数据从长格式转换为宽格式
reshape wide new_insured_year, i(stkcd) j(year_id)
save "截面数据2.dta",replace


use "合并集.dta", clear
destring year,replace
global xx Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge
bysort stkcd :egen ever_insured = max(insured)
gen treated = (ever_insured == 1)
* 对每个stkcd标记第一次购买董责险的年份
bysort stkcd: egen first_insured_year = min(cond(insured == 1, year, .))
gen pre_insured_year = first_insured_year - 1
*drop if first_insured_year == 2007
*keep if (treated==1 & year == pre_insured_year)|(treated==1 & year == pre_insured_year+1)|(treated==1 & year == pre_insured_year+2)
*gen post = 0
*replace post = 1 if year>=first_insured_year
*gen period = (year == first_insured_year)
save 实验组.dta,replace

use "合并集.dta", clear
destring year,replace
global xx Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge
bysort stkcd :egen ever_insured = max(insured)
gen treated = (ever_insured == 1)
* 对每个stkcd标记第一次购买董责险的年份
bysort stkcd: egen first_insured_year = min(cond(insured == 1, year, .))
gen pre_insured_year = first_insured_year - 1
drop if first_insured_year ==2007
merge m:1 stkcd using "截面数据2.dta"
*keep if _merge == 3
*drop _merge
destring new_insured_year1 new_insured_year2 new_insured_year3 new_insured_year4 new_insured_year5,replace

*keep if (treated == 0 & year == new_insured_year1)|(treated == 0 & year == new_insured_year1+1)|(treated == 0 & year == new_insured_year1+2)|(treated == 0 & year == new_insured_year2)|(treated == 0 & year == new_insured_year2+1)|(treated == 0 & year == new_insured_year2+2)|(treated == 0 & year == new_insured_year3)|(treated == 0 & year == new_insured_year3+1)|(treated == 0 & year == new_insured_year3+2)|(treated == 0 & year == new_insured_year4)|(treated == 0 & year == new_insured_year4+1)|(treated == 0 & year == new_insured_year4+2)|(treated == 0 & year == new_insured_year5)|(treated == 0 & year == new_insured_year5+1)|(treated == 0 & year == new_insured_year5+2)

*gen post = (year == new_insured_year1+2)|(year == new_insured_year2+2)|(year == new_insured_year3+2)|(year == new_insured_year4+2)|(year == new_insured_year5+2)|(year == new_insured_year1+1)|(year == new_insured_year2+1)|(year == new_insured_year3+1)|(year == new_insured_year4+1)|(year == new_insured_year5+1)

*gen period = (year == new_insured_year1+1 )|(year == new_insured_year1+2 )|(year == new_insured_year1+3 )|(year == new_insured_year1+4 )|(year == new_insured_year1+5)

*save 控制组.dta,replace
*append using 实验组.dta
gen current = (treated == 0 & year == new_insured_year1+1)|(treated == 0 & year == new_insured_year2+1)|(treated == 0 & year == new_insured_year3+1)|(treated == 0 & year == new_insured_year4+1)|(treated == 0 & year == new_insured_year5+1)|(treated == 1 & year == first_insured_year)

gen policy_year = year if current == 1
bysort stkcd: replace policy_year = year if current == 1
rename policy_year policy_year1
bysort stkcd : egen policy_year = max(policy_year1)
drop policy_year1
gen time = .
replace time = 1 if year == policy_year - 1
replace time = 2 if year == policy_year
replace time = 3 if year == policy_year + 1
keep if time != .
save "did.dta",replace

use did.dta,clear
gen post = (time ==2|time == 3 )
gen intervention = post * treated
destring stkcd,replace
tsset stkcd year
tvdiff sells intervention current $xx i.year i.Industry1 , model(ols) pre(1) post(1) vce(r) test_tt graph
reghdfe sells post treated  intervention $xx , absorb(year#Industry1) vce(r)
ttest sells if time == 1, by(treated)



