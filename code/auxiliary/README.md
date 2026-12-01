# Auxiliary scripts

These are working scripts retained for reference. They are **not** part of the main replication path (which is `master.do` → `data_prep.do` → `analysis.do`). They contain earlier versions, alternative specifications, and exploratory analyses that were run during the research process.

| File | Description |
|------|-------------|
| `数据清洗.do` | Early data-cleaning version (Sobel mediation test on tax-avoidance measures). Superseded by `data_prep.do`. |
| `副本.do`, `DID副本.do`, `又又又又一个副本.do` | Successive working copies of the main script with alternative DID / event-study / factor-analytic specifications. |
| `数据处理dofile.do` | Standalone preprocessing of CSMAR governance and financial-statement files (produces the strategic-aggressiveness index). |
| `计算代码.do` | Constructs the province-level marketization index from the Fan-Wang-Zhang index files. |
| `小札论文.do` | Short exploratory regression on tax avoidance and insider selling (not in the paper). |

**Note:** These files retain their original hardcoded Windows paths (`D:\论文\...`). They are archived "as is" for transparency and are not needed to reproduce the paper's tables. All path-dependent code in the main replication path has been converted to relative global macros in `config.do`.
