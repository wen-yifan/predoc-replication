# Data Inventory and Sources

**Important:** All raw data used in this study are licensed commercial databases (CSMAR and Wind). They are **not distributed** with this replication package. This file documents what was used, where it comes from, and what each file is for, so that a researcher with database access can reconstruct the analysis.

---

## 1. Primary data sources

| Source | Access | Used for |
|--------|--------|----------|
| **CSMAR** (China Stock Market & Accounting Research Database), Shenzhen Troman Information Technology | Institutional subscription | Stock returns, trading, executive shareholdings and compensation, firm financials, governance, ownership |
| **Wind Information Co.** | Institutional subscription | D&O insurance adoption information, supplementary firm data |
| **Fan-Wang-Zhang Marketization Index** (王小鲁、樊纲、余静文《中国分省份市场化指数报告》) | Published index tables | Province-level marketization (external-monitoring heterogeneity) |

Per the database licensing agreements, these data cannot be redistributed. Users must obtain them independently.

---

## 2. Raw input files expected in `data/raw/`

These are the files read by `data_prep.do`. File names are retained as in the original working directory.

### Core variables

| File | Content | Constructed variable |
|------|---------|---------------------|
| `董责险投保信息统计表.csv` | D&O insurance adoption records | `Insured` (1 = purchased, 0 = not) |
| `个人高管减持.csv` | Individual executive share-sale transactions | `Sell` (any sale), `Sells` (shares sold / tradable shares), `Sellratio` |
| `基本信息.csv` | Firm listing information | Firm age, listing year |
| `流通股数.csv` | Tradable shares outstanding | `stknum` (denominator for selling) |
| `常用控制变量-已剔除未缩尾.dta` | Firm-level controls | `Growth`, `Liquid`, `ROE`, `Size`, `FIXED`, `Lev`, `TOP1`, `Indep`, `TobinQ`, `Board`, `FirmAge` |

### Mechanism and heterogeneity variables

| File | Content | Constructed variable |
|------|---------|---------------------|
| `年收盘价.csv` | Annual closing prices | Risk-aversion index (`RAI`) |
| `vip-董监高薪酬与持股.csv` | Executive compensation | `Overconfidence` (top-3 pay / total pay), risk preferences |
| `股权性质.csv` | Ownership type | `gz` (state-owned dummy) |
| `总资产.csv`, `营业收入.csv` | Total assets, revenue | Growth controls |
| `1997-2023年市场化总指数和各分项指数.xlsx` | Provincial marketization | Market environment split |
| `公司资料.xlsx` | Firm province / registration | Market-index merge key |

### Strategic aggressiveness input (from `数据处理dofile.do`)

| File | Content |
|------|---------|
| `CG_Ybasic.xlsx`, `FS_Combas.xlsx`, `FS_Comins.xlsx`, `PT_LCRDSPENDING.xlsx` | CSMAR governance and financial-statement files used to build the six-component strategic-aggressiveness index |

---

## 3. Sample construction

1. Initial sample: Chinese A-share listed firms, 2007--2022.
2. Aggregate individual executive sales to the firm-year level.
3. Exclude financial firms and ST/PT firms.
4. Drop observations with missing data.
5. Winsorize continuous variables at the 1st and 99th percentiles.
6. Final sample: **43,948 firm-year observations**.

---

## 4. Processed data (not distributed)

`data_prep.do` generates intermediate `.dta` files such as:

- `董责险投保信息.dta`, `基本信息.dta`, `stocknum.dta`, `控制变量.dta`
- `合并集.dta` → `合并集1.dta` → `合并集2.dta` (main analysis panel)
- `中介效应.dta`, `异质性.dta`, `gz.dta`, `前三相对薪酬.dta`

These are derived from the licensed raw files and are therefore also excluded. Running `data_prep.do` on a machine with the raw data regenerates them.

---

## 5. Regression outputs

Pre-generated regression outputs from the original analysis are collected in `output/tables/` for reference (e.g., `主回归.xlsx`, `PSM.xlsx`, `工具变量.xlsx`, `medi.xlsx`, `稳健.xlsx`, `异质性.xlsx`, `tab01.xlsx`, `tab02.xlsx`). These are exported by `analysis.do` via `outreg2` and correspond to Tables 2--12 of the paper.
