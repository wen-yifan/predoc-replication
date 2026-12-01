cd "D:\论文\论文甲\数据1"
use "控制变量.dta",clear
drop stkcd
rename id stkcd
destring year,replace
save "1.dta",replace

use "避税活动指标.dta",clear
winsor2 RATE_diff LRATE_diff BTD TACC DDBTD,replace cuts(1 99)
merge 1:1 stkcd year using "1.dta"
drop if year <2015
drop if year = 2022
xtset stkcd year
xtreg RATE_diff TOP1 Growth Liquid ROE Size FIXED Lev Indep TobinQ Board FirmAge i.year,fe