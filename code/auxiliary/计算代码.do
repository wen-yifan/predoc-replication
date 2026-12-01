
* 1.打开文件所在路径（根据自己的情况选定）
cd F:\2023\市场化指数\excel填充\1997-2023年市场化总指数和各分项指数


* 2.计算市场化指数
* 2.1 市场化指数
import excel 1997-2023年市场化总指数和各分项指数.xlsx, firstrow clear
sort 省份 year
save 1997-2023年市场化总指数和各分项指数.dta, replace
export excel 1997-2023年市场化总指数和各分项指数.xlsx, firstrow(var) replace

* 2.2 公司资料
import excel 公司资料.xlsx, firstrow clear

* 剔除最后两行数据
drop if 证券简称==""
	
* 生成从上市年份开始到2023年的数据
gen 上市年份=real(substr(上市日期, 1, 4)) 
expand 2023-上市年份+1  //拓展的年份数为“2023-上市年份+1”
bys 证券代码: gen year=上市年份+_n-1

* 选择年份
keep if year>=1997 & year<=2023
 
* 省份
replace 省份=substr(省份, 1, 6) if !regexm(省份, "内蒙古") & !regexm(省份, "黑龙江")
replace 省份=substr(省份, 1, 9) if regexm(省份, "内蒙古") | regexm(省份, "黑龙江")

* 2.3 匹配数据
merge m:1 省份 year using 1997-2023年市场化总指数和各分项指数.dta, nogen keep(1 3)
  
gen code=real(substr(证券代码, 1, 6))
replace 证券代码=substr(证券代码, 1, 6)


* 3.保存并导出计算结果
sort code year
order code 证券代码 year 证券简称 上市日期 上市年份 成立日期 省份 城市 market
save 计算结果.dta, replace
export excel 计算结果.xlsx, firstrow(var) replace

