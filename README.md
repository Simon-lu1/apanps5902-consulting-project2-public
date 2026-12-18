# APANPS5902 Consulting Project 2: Salud Totalmente medication adherence

Client: Liam Chen, Director of Population Health, Salud Totalmente (fictional insurer).
Goal: measure and improve medication adherence for heart-disease patients
(ACE inhibitors, beta blockers, statins). Analysis must be done in **R**.

Team: Fan Yang, Qingchuan Lu

## Layout
- `data/`: the two course CSV files go here. They are not included in this repository; see [`data/README.md`](data/README.md).
  - `adherence.csv`: pharmacy-fill panel data. One row per interval `[t1, t2)` in days since diagnosis; `ace`, `bb`, `statin` = 1 if the patient had that medication during the interval.
  - `baseline measurements.csv`: one row per patient (`id, age, gender, region, diabetes, baseline.condition`).
- `part1/part1_calculations.R`: Part 1 quiz calculations (Q1-Q10).
- `part2/Medication Adherence -- Report.Rmd` / `.html`: Part 2 adherence report (Q1-Q10 for all three medicines).
- `part2/Medication Adherence -- Independent Investigation.Rmd` / `.html`: Part 2 independent investigation (about 500 words): when patients stop, whether they come back after a gap, and which patients to target.
- `part3/`: Part 3 code review. The two `-- Technical Version.html` files are the Part 2 reports with all code shown, built by `make_technical_versions.R` without changing the Part 2 `.Rmd` files. The two `.Rmd` files are identical copies from `part2/`, so all four submission files are in this folder.
- `part4/Part_4.pdf`: Part 4 client presentation (8 slides): findings, recommendations and the Phase 2 proposal.
- `part5/Training-Materials.Rmd` / `.html` / `.md`: Part 5 training material for new consultants. GitHub displays the `.md` copy directly.

## How to run
1. Install the R packages once:
   `install.packages(c("data.table", "DT", "broom", "survival", "ggplot2", "rmarkdown"))`
2. Put the two CSV files in `data/`.
3. Run the code. Each file finds the CSV files on its own, whether they are in the same folder as the code, in `data/`, or in `../data/`, so it works in this repository layout and in a flat folder with the CSVs next to the files.
   - Part 1: `Rscript part1/part1_calculations.R` (from the repository root or from `part1/`)
   - Part 2: open the `.Rmd` in RStudio and click **Knit**.
   - Part 3: `Rscript part3/make_technical_versions.R` (from the repository root or from `part3/`)
   - Part 5: open `part5/Training-Materials.Rmd` in RStudio and click **Knit**.

## Part 1 answers

| Q | Answer | Q | Answer |
|---|---|---|---|
| 1 | 54.4 | 6 | Younger (64.87 vs 65.49), p < 0.001 |
| 2 | 0.599 | 7 | 0.983 |
| 3 | 38.0 | 8 | 1.76 |
| 4 | 0.025 | 9 | 0.200 |
| 5 | 65.9 | 10 | 125.91 |

## Data facts (initial check)
- 50,000 patients, 1,562,277 adherence rows, no missing values.
- Each patient's intervals start at day 0 and are contiguous (no gaps/overlaps).
- Follow-up length varies from 32 to 2,654 days (median 457).

## Deliverables
1. Calculations (quiz)
2. Report and independent investigation
3. Code review
4. Presentation
5. Training materials

## Contributors

- **Parts 1-3:** [Fan Yang](https://github.com/yang200347) and [Qingchuan Lu](https://github.com/Simon-lu1) (joint team work)
- **Part 4:** [Qingchuan Lu](https://github.com/Simon-lu1)
- **Part 5:** written by [Qingchuan Lu](https://github.com/Simon-lu1), submitted as a team with [Fan Yang](https://github.com/yang200347)
