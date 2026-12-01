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
destring year,replace
gen post = year >= 2020
//DID
reghdfe sells insured post insured#post Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge , absorb(Industry1#year)
//平衡趋势检验
foreach yr in 2007 2008 2009 2010 2011 2012 2013 2014 2015 2016 2017 2018 2019 {
    gen pre_`yr' = (year == `yr') * insured
}

* 包含预处理期交互项的DID模型
reghdfe sells insured post insured#post pre_2007 pre_2008 pre_2009 pre_2010 pre_2011 pre_2012 pre_2013 pre_2014 pre_2015 pre_2016 pre_2017 pre_2018 pre_2019 ///
Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, absorb(Industry1)

destring stkcd ,replace
xtset stkcd year
*DID回归
tvdiff sells insured year Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, pre(12) post(3)  model(fe) vce(cluster stkcd)  test_tt graph save_graph(1)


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
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge if _weight!=., absorb(Industry1 year)
est store m3
//1:2
psmatch2 insured $xx, out(sells) logit neighbor(2) common caliper(0.05) ties
pstest $xx, both graph
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge if _weight!=., absorb(Industry1 year)
est store m4
//核匹配
psmatch2 insured $xx, out(sells) logit kernel
pstest $xx, both graph
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge if _weight!=., absorb(Industry1 year)
est store m5
//半径匹配
psmatch2 insured $xx, out(sells) logit caliper(0.05) common
pstest $xx, both graph
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge if _weight!=., absorb(Industry1 year)
est store m6

outreg2 [m3 m4 m5 m6] using PSM.xlsx, excel replace dec(3)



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
outreg2 using iv.xlsx,replace se dec(3) nocons e(widstat idstat idp j jp)
ivreghdfe sells Growth Liquid ROE Size Lev TOP1 Indep TobinQ Board FirmAge (insured = industry_insured wz), absorb(year) r first savefirst savefp(f1) cluster(stkcd)
est store iv1
outreg2 using iv.xlsx,append se dec(3) nocons e(widstat idstat idp j jp)
* GMM
ivreghdfe sells Growth Liquid ROE Size Lev TOP1 Indep TobinQ Board FirmAge (insured = industry_insured wz), absorb(year) r first savefirst savefp(f2) cluster(stkcd) gmm2s
estimates restore f2insured
outreg2 using iv.xlsx,append se dec(3) nocons e(widstat idstat idp j jp)
ivreghdfe sells Growth Liquid ROE Size Lev TOP1 Indep TobinQ Board FirmAge (insured = industry_insured wz), absorb(year) r first savefirst savefp(f1) cluster(stkcd) gmm2s
est store iv2
outreg2 using iv.xlsx,append se dec(3) nocons e(widstat idstat idp j jp)
* LIML
ivreghdfe sells Growth Liquid ROE Size Lev TOP1 Indep TobinQ Board FirmAge (insured = industry_insured wz), absorb(year) r first savefirst savefp(f3) cluster(stkcd) liml
estimates restore f3insured
outreg2 using iv.xlsx,append se dec(3) nocons e(widstat idstat idp j jp)
ivreghdfe sells Growth Liquid ROE Size Lev TOP1 Indep TobinQ Board FirmAge (insured = industry_insured wz), absorb(year) r first savefirst savefp(f3) cluster(stkcd) liml
est store iv3
outreg2 using iv.xlsx,append se dec(3) nocons e(widstat idstat idp j jp)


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

reghdfe sells l_insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge , absorb(Industry1 year)
est store m8

reghdfe sells l_insured l_Growth l_Liquid l_ROE l_Size l_FIXED l_Lev l_TOP1 l_Indep l_TobinQ l_Board l_FirmAge , absorb(Industry1 year)
est store m9
outreg2 [m8 m9] using 滞后解释变量.xlsx, excel replace dec(3)

*Heckman
use "合并集.dta",clear
* 使用Probit模型预测公司是否购买董责险
probit insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge
* 计算线性预测值，即Probit模型的预测概率的对数几率
predict y_hat, xb
* 计算逆米尔斯比率（IMR）
gen IMR = normalden(y_hat) / normal(y_hat)
* 将IMR作为控制变量加入到主回归模型中
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge IMR, absorb(Industry1 year) vce(cluster Industry1)

//稳健性
*替换变量
use "合并集.dta",clear
reghdfe sell insured , absorb(Industry1 year)
est store reg1
reghdfe sell insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge , absorb(Industry1 year)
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
reghdfe sells insured , absorb(Industry1 year)
est store reg3
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge , absorb(Industry1 year)
est store reg4
outreg2 [reg3 reg4] using 稳健.xlsx,append se dec(3)

//进一步分析
*因果推断分析（因子分析）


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

//中介效应回归分析
* 第零步：自变量对因变量的总效应
reghdfe sells insured Liquid Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, ///
absorb(Industry1 year)
est store TotalEffect
outreg2 using medi.xlsx, replace se dec(3) tstat nocons

*第一步
reghdfe RAI insured  Liquid  Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, ///
absorb(Industry1 year)
est store M1
outreg2 using medi.xlsx, append se dec(3) tstat nocons

reghdfe overconfidence2 insured  Liquid  Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, ///
absorb(Industry1 year)
est store M2
outreg2 using medi.xlsx, append se dec(3) tstat nocons

*第二步
reghdfe sells insured RAI overconfidence2 RAI_overconfidence2  Liquid  Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, ///
absorb(Industry1 year)
est store medi
outreg2 using medi.xlsx, append se dec(3) tstat nocons
* Bootstrap配置，重复500次抽样
bootstrap a=_b[insured] b=_b[RAI] c=_b[overconfidence2] d =_b[RAI_overconfidence2], reps(500) nodots: ///
reghdfe sells insured RAI overconfidence2 RAI_overconfidence2  Liquid  Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, ///
absorb(Industry1 year)


//因子分析法因果推断
*变量定义
* 定义干预变量
use "合并集.dta",clear
destring year,replace
gen post = (year >= 2020)  // 2020年及以后为干预期

* 为每个stkcd在2019年的受保险状态创建一个变量
bysort stkcd: egen insured_2019 = max(insured * (year == 2019))

* 为每个stkcd在2020年的受保险状态创建一个变量
bysort stkcd: egen insured_2020 = max(insured * (year == 2020))
gen treated = (insured_2019 == 0 & insured_2020 == 1)
save "合并集.dta",replace

*回归分析
use "合并集.dta",clear

destring stkcd ,replace
global covariates1 "Size Lev ROE Liquid AssetGrowth Invest1 Loss Board Indep TOP1 Balance1 Herfindahl3  Seperate BM  TobinQ SOE FirmAge INST Mshare Ofee Mfee ATO   AuditFee Employee TMTAge Bank FinInst Female FinBack OverseaBack TMTPay1 SA KZ FC"
global covariates "Size Lev ROA ROE GrossProfit NetProfit Liquid Quick Cashflow Growth AssetGrowth"
global covariate "Growth Liquid Size Lev TOP1 Indep TobinQ Board FirmAge Female SOE SA Balance1 Mshare"
*估计共同因子
*log using "factor_analysis_results.log", replace
factortest $covariates
*pwcorr $covariates1
factor $covariates if treated == 0,pcf
* 保存并查看因子分析的统计结果
*screeplot, type(dot)
*graph export "scree_plot.png", as(png) replace
rotate
predict factor1 factor2 factor3 factor4
*factor7 factor8 factor9 factor10 factor11 factor12 factor13
*log close

* 在断点之前估计模型（假设2020年是断点）
regress sells factor1 factor2 factor3 factor4   if treated==1&post==0
estimates store Pre2020

* 在断点之后估计模型
regress sells factor1 factor2 factor3 factor4  if treated==1&post==1
estimates store Post2020


* 断点检验
suest Pre2020 Post2020
test [Pre2020_mean]factor1 = [Post2020_mean]factor1
gen causal_effects1 = [Post2020_mean]factor1-[Pre2020_mean]factor1
chowtest sells factor1 if treated==1  ,group(post)

suest Pre2020 Post2020
test [Pre2020_mean]factor2 = [Post2020_mean]factor2
gen causal_effects2 = [Post2020_mean]factor2-[Pre2020_mean]factor2
chowtest sells factor2 if treated==1  ,group(post)

suest Pre2020 Post2020
test [Pre2020_mean]factor3 = [Post2020_mean]factor3
gen causal_effects3 = [Post2020_mean]factor3-[Pre2020_mean]factor3
chowtest sells factor3 if treated==1  ,group(post)

suest Pre2020 Post2020
test [Pre2020_mean]factor4 = [Post2020_mean]factor4
gen causal_effects4 = [Post2020_mean]factor4-[Pre2020_mean]factor4
chowtest sells factor4 if treated==1  ,group(post)
