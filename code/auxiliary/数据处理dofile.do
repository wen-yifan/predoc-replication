
import excel CG_Ybasic.xlsx, sheet("sheet1") firstrow clear
labone,nrow(1)
drop in 1/2
keep if strmatch( Reptdt , "*12-31*")
gen year = substr( Reptdt ,1,4)
destring _all,replace
ren Stkcd id
order id year
save CG_Ybasic,replace
import excel FS_Combas.xlsx, sheet("sheet1") firstrow clear
labone,nrow(1)
drop in 1/2
keep if Typrep == "A"
drop Typrep
keep if strmatch( Accper , "*12-31*")
gen year = substr( Accper ,1,4)
destring _all,replace
ren Stkcd id
drop Accper ShortName
order id year
save FS_Combas,replace
import excel FS_Comins.xlsx, sheet("sheet1") firstrow clear
labone,nrow(1)
drop in 1/2
keep if Typrep == "A"
drop Typrep
keep if strmatch( Accper , "*12-31*")
gen year = substr( Accper ,1,4)
destring _all,replace
ren Stkcd id
drop Accper ShortName
order id year
save FS_Comins,replace
import excel PT_LCRDSPENDING.xlsx, sheet("sheet1") firstrow clear
labone,nrow(1)
drop in 1/2
keep if Source == "0"
keep if StateTypeCode == "1"
keep if strmatch( EndDate , "*12-31*")
gen year = substr( EndDate ,1,4)
destring _all,replace
ren Symbol id
drop EndDate Source StateTypeCode
order id year
keep id year RDSpendSum
replace RDSpendSum=0 if RDSpendSum==.
keep if year <= 2022
save PT_LCRDSPENDING,replace



use FS_Combas,clear
merge 1:1 id year using 企业基本信息
keep if _merge ==3
drop _merge
drop if STPT==1
drop if 金融业==1
drop if 资不抵债==1
merge 1:1 id year using CG_Ybasic
drop  if _merge ==2
drop _merge
merge 1:1 id year using FS_Comins
drop  if _merge ==2
drop _merge
merge 1:1 id year using PT_LCRDSPENDING
drop  if _merge ==2
bys id : gen n = _N
drop if n <5
drop _merge Reptdt n
replace RDSpendSum=0 if RDSpendSum==.
xtset id year
g x1 = A001218000 / B001101000
g x2 = B001101000/l.B001101000 - 1
g x3 = Y0601b / B001101000 * 10000
g x4 = (B001209000+ B001210000)/ B001101000
g a0 = Y0601b
bys id (year):gen a1=Y0601b[_n-1]
bys id (year):gen a2=Y0601b[_n-2]
bys id (year):gen a3=Y0601b[_n-3]
bys id (year):gen a4=Y0601b[_n-4]
egen 员工标准差 =rowsd(a0 a1 a2 a3 a4)
foreach var of varlist Y0601b {
	bys id (year):gen `var'1=`var'[_n-1]
	bys id (year):gen `var'2=`var'[_n-2]
    bys id (year):gen `var'3=`var'[_n-3]
	bys id (year):gen `var'4=`var'[_n-4]
	bys id (year):gen `var'0=`var'
	g `var'_mean = (`var'1+`var'2+`var'3+`var'4+`var'0) / 5
}
foreach var of varlist a0 a1 a2 a3 a4{
drop if `var'==.
}
g x5 = 员工标准差 / Y0601b_mean
g x6 = A001212000 / A001000000
foreach var of varlist x1 x2 x3 x4 x6 x5{
	drop if `var'==.
	drop if `var'==0
}
keep id year IndustryName Industry1 Industry2 x1 x2 x3 x4 x5 x6 
**至此六个维度的数据已经生成**下面是分组赋值**
bysort year Industry2: egen y1=xtile(x1), n(5)
bysort year Industry2: egen y2=xtile(x2), n(5)
bysort year Industry2: egen y3=xtile(x3), n(5)
bysort year Industry2: egen y4=xtile(x4), n(5)
bysort year Industry2: egen y5=xtile(x5), n(5)
bysort year Industry2: egen y6=xtile(x6), n(5)
replace y6 = 100 if y6==1
replace y6 = 200 if y6==2
replace y6 = 300 if y6==3
replace y6 = 400 if y6==4
replace y6 = 500 if y6==5
replace y6 = 1 if y6 == 500
replace y6 = 2 if y6 == 400
replace y6 = 3 if y6 == 300
replace y6 = 4 if y6 == 200
replace y6 = 5 if y6 == 100
foreach var of varlist y1 y2 y3 y4 y5 y6 {
	replace `var'=`var'-1
}
g 企业战略激进度 = y1+ y2+ y3+ y4+ y5+ y6
su 企业战略激进度
g 企业战略 = "防御型企业战略" if 企业战略激进度>= 0 & 企业战略激进度<=6
replace 企业战略 = "分析型企业战略"  if 企业战略激进度>= 7 & 企业战略激进度<=17
replace 企业战略 = "进攻型企业战略"  if 企业战略激进度>= 18 & 企业战略激进度<=24
g 防御型企业战略 = (企业战略激进度>= 0 & 企业战略激进度<=6)
g 分析型企业战略 = (企业战略激进度>= 7 & 企业战略激进度<=17)
g 进攻型企业战略 = (企业战略激进度>= 18 & 企业战略激进度<=24)
sort id year
label var x1 "创新倾向"
label var x2 "成长性"
label var x3 "生产效率"
label var x4 "市场扩张倾向"
label var x5 "组织结构稳定性"
label var x6 "资本密度"
label var y1 "创新倾向得分"
label var y2 "成长性得分"
label var y3 "生产效率得分"
label var y4 "市场扩张倾向得分"
label var y5 "组织结构稳定性得分"
label var y6 "资本密度得分"
label var 企业战略激进度 "值越大，战略越激进"
save 最终结果-企业战略激进度_王墨林,replace

export excel using 最终结果-企业战略激进度_王墨林.xlsx, firstrow(variables) replace
keep in 1
export excel using 123.xlsx, firstrow(varlabels) replace

