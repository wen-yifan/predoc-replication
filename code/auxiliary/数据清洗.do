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
keep if _merge == 3
drop _merge
merge 1:1 stkcd year using "stocknum.dta"
keep if _merge == 3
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

//主回归
use "合并集.dta",clear
reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge , absorb(Industry1 year)

//替换变量
use "合并集.dta",clear
reghdfe sell insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge , absorb(Industry1 year)

//PSM
use "合并集.dta",clear
//ssc install psmatch2s\
//样本随机排序
set seed 0001
gen ranorder=runiform()
sort ranorder
//近邻匹配1：1
psmatch2 insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, outcome(sells) logit ties ate neighbor(1) common caliper(.05) odds

pstest Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge,both graph
//卡尺匹配
psmatch2 insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, outcome(sells) logit caliper(0.05) common
pstest Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge,both graph
//核匹配
psmatch2 insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, outcome(sells) logit kernel common
pstest Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge,both graph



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

//中介效应回归分析（RAI）

reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, absorb(Industry1 year)

reghdfe RAI insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, absorb(Industry1 year)

// 提取并存储系数和标准误
scalar a = _b[insured]
scalar SE_a = _se[insured]

reghdfe sells insured RAI Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, absorb(Industry1 year)

// 提取并存储系数和标准误
scalar b = _b[RAI]
scalar SE_b = _se[RAI]

// 计算Sobel测试统计量
scalar sobel = (a * b) / sqrt((b^2 * SE_a^2) + (a^2 * SE_b^2))

// 显示Sobel测试结果
di "Sobel test statistic = " sobel
// 计算P值
di "P-value = " 2 * (1 - normal(abs(sobel)))
*RAI分析结束




//overconfidence1

reghdfe sells insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, absorb(Industry1 year)

reghdfe overconfidence1 insured Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, absorb(Industry1 year)

// 提取并存储系数和标准误
scalar a = _b[insured]
scalar SE_a = _se[insured]

reghdfe sells insured overconfidence1 Growth Liquid ROE Size FIXED Lev TOP1 Indep TobinQ Board FirmAge, absorb(Industry1 year)

// 提取并存储系数和标准误
scalar b = _b[overconfidence1]
scalar SE_b = _se[overconfidence1]

// 计算Sobel测试统计量
scalar sobel = (a * b) / sqrt((b^2 * SE_a^2) + (a^2 * SE_b^2))

// 显示Sobel测试结果
di "Sobel test statistic = " sobel
// 计算P值
di "P-value = " 2 * (1 - normal(abs(sobel)))
