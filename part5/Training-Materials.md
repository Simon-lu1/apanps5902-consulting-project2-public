# Medication Adherence: Training Material

*Qingchuan Lu, Fan Yang*

## Introduction

This training material explains three common challenges when working with medication adherence data. The `adherence.csv` file has multiple rows for each patient, and each row covers a different time period. The following examples show how to calculate medication coverage, identify patients who started medication within 14 days, and measure continuous medication periods using R.

## Challenge 1: Count days, not rows

**Why it is difficult.** Interval lengths are different, so averaging the 0/1 medicine flags across rows gives each row the same weight even when one row represents many more days. Records that cross day 365 also need to be clipped at the end of the one-year window. This technique was used in Q2-Q4 and Q9 of the adherence report.

``` r
example <- adherence[id == example.id][1:5, .(t1, t2, days = t2 - t1, ace)]
show.table(example)
```

| t1  | t2  | days | ace |
|-----|-----|------|-----|
| 0   | 32  | 32   | 0   |
| 32  | 33  | 1    | 1   |
| 33  | 62  | 29   | 1   |
| 62  | 63  | 1    | 0   |
| 63  | 100 | 37   | 0   |

``` r
correct <- window.adherence(ids.one.year, "ace", 0, one.year)[, mean(adherence)]
row.mean <- adherence[id %in% ids.one.year & t1 < one.year,
                      .(x = mean(ace)), by = id][, mean(x)]
show.table(data.table(Method = c("Day-weighted (correct)", "Average rows"),
                      ACE.Adherence = c(correct, row.mean)))
```

| Method                 | ACE.Adherence |
|------------------------|---------------|
| Day-weighted (correct) | 0.599         |
| Average rows           | 0.536         |

In the example above, row 2 lasts 1 day and row 3 lasts 29 days, yet averaging rows gives them equal weight.

**Result.** The day-weighted method gives an average one-year ACE inhibitor adherence of **59.9%**, compared with 53.6% when averaging rows. It measures the actual share of the first 365 days covered by the medicine. A new consultant should always clip intervals to the analysis window and weight medication status by the number of days in each interval.

## Challenge 2: Turn repeated records into one patient-level flag

**Why it is difficult.** Each patient has multiple records, but we need one result for each patient. To check whether a patient started medication within 14 days, we look for any record where the medication was available and `t1 < 14`. Using `t2 <= 14` may miss patients who started early but still had medication after day 14.

``` r
first.bb <- adherence[bb == 1, .SD[1], by = id]
late.starter <- first.bb[t1 > 0 & t1 < two.weeks & t2 > two.weeks][1, id]
show.table(adherence[id == late.starter][1:4, .(t1, t2, bb)])
```

| t1  | t2  | bb  |
|-----|-----|-----|
| 0   | 5   | 0   |
| 5   | 30  | 1   |
| 30  | 35  | 1   |
| 35  | 40  | 0   |

``` r
bb.correct <- initiated.early("bb")[, mean(initiated)]
bb.wrong <- adherence[, .(v = any(t2 <= two.weeks & bb == 1)), by = id][, mean(v)]
show.table(data.table(Rule = c("Any medication record starts before day 14",
                               "Medication record ends by day 14"),
                      Percent = 100 * c(bb.correct, bb.wrong)), digits = 1)
```

| Rule                                       | Percent |
|--------------------------------------------|---------|
| Any medication record starts before day 14 | 65.9    |
| Medication record ends by day 14           | 28.8    |

This patient started a beta blocker on day 5, inside the window, but the record runs to day 30, so the `t2 <= 14` rule misses them.

**Result.** The correct rule finds that **65.9%** of patients started a beta blocker within two weeks; the `t2 <= 14` rule would report only 28.8%. Grouping with `by = id` turns the panel data into one value per patient. The same method can also be used for ACE inhibitors and statins.

## Challenge 3: One continuous medication period can span many rows

**Why it is difficult.** A patient can have several consecutive records even while a medication remains on hand. One row with `statin = 1` may only show part of a continuous statin period. Consecutive records with the same medication status need to be combined before duration is measured. This idea was used in Q10 and the independent investigation.

``` r
example.statin <- adherence[id == example.id, .(t1, t2, statin)]
show.table(example.statin)
```

| t1  | t2  | statin |
|-----|-----|--------|
| 0   | 32  | 1      |
| 32  | 33  | 1      |
| 33  | 62  | 1      |
| 62  | 63  | 1      |
| 63  | 100 | 1      |
| 100 | 130 | 1      |
| 130 | 132 | 1      |
| 132 | 162 | 1      |
| 162 | 166 | 1      |
| 166 | 200 | 1      |
| 200 | 230 | 1      |
| 230 | 234 | 1      |
| 234 | 260 | 1      |
| 260 | 273 | 1      |
| 273 | 303 | 0      |

``` r
episodes <- first.episode("statin")
first.row.only <- adherence[statin == 1, .SD[1], by = id][, mean(t2 - t1)]
show.table(data.table(Method = c("Collapse consecutive records", "First record only"),
                      Mean.Statin.Days = c(mean(episodes$duration), first.row.only)), digits = 1)
```

| Method                       | Mean.Statin.Days |
|------------------------------|------------------|
| Collapse consecutive records | 149.7            |
| First record only            | 32.2             |

In this example, the first statin record covers only 32 days, but the full continuous period lasts 273 days. This shows why we need to combine consecutive records instead of looking at only one row.

**Result.** Collapsing consecutive records gives an average first statin period of **149.7 days**, compared with 32.2 days from the first record only. `rleid()` identifies consecutive runs with the same medication status, allowing the full continuous period to be measured instead of only the first record.

## Key Instructions for New Consultants

1.  Sort the panel data by `id` and `t1` before any order-dependent calculation.
2.  For adherence, think in **days**, not rows, and define the required follow-up period before calculating.
3.  Use `by = id` to create patient-level measures, then join those measures to `baseline measurements.csv` by `id` before modeling.
