# Part 1: Calculations
# Run from the repository root or the part1 folder: Rscript part1_calculations.R

library(data.table)

# Look for the CSV files in the working directory, in data/, or in ../data/,
# so the script runs from the repository root, from part1/, or next to the data.
data.dir <- c(".", "data", "../data")
data.dir <- data.dir[file.exists(file.path(data.dir, "adherence.csv"))][1]
if(is.na(data.dir)) stop("Cannot find adherence.csv. Run this script from the folder that contains the CSV files.")
adherence <- fread(file.path(data.dir, "adherence.csv"))
baseline  <- fread(file.path(data.dir, "baseline measurements.csv"))

one_year <- 365

# Follow-up length per patient = last day covered by their records (max t2).
followup <- adherence[, .(followup_days = max(t2)), by = id]

# Q1: percentage of patients with at least 1 year (365 days) of records.
q1 <- followup[, mean(followup_days >= one_year) * 100]
cat(sprintf("Q1: %.1f%% of patients have >= 365 days of records\n", q1))

# Days of possession of a medication within the first year after diagnosis.
# Each row covers days [t1, t2); clip it to the window [0, 365).
days_in_first_year <- function(dat, med) {
  dat[, overlap := pmax(0, pmin(t2, one_year) - pmax(t1, 0))]
  dat[, .(days_possessed = sum(overlap * get(med))), by = id]
}

# One-year adherence for one medication, restricted to patients with
# at least 1 year of follow-up.
one_year_adherence <- function(med) {
  eligible_ids <- followup[followup_days >= one_year, id]
  dat <- adherence[id %in% eligible_ids]
  possessed <- days_in_first_year(dat, med)
  possessed[, adherence := days_possessed / one_year]
  possessed[]
}

# Q2: average one-year adherence for ACE inhibitors.
ace_adherence <- one_year_adherence("ace")
q2 <- mean(ace_adherence$adherence)
cat(sprintf("Q2: average one-year ACE adherence = %.3f (n = %d patients)\n",
            q2, nrow(ace_adherence)))

# Q3: share of first-year days on which patients possessed all 3 medications,
# among patients with at least 1 year of follow-up.
eligible <- adherence[id %in% followup[followup_days >= one_year, id]]
eligible[, overlap := pmax(0, pmin(t2, one_year) - pmax(t1, 0))]
all_three_days <- eligible[, .(days_all_three = sum(overlap * (ace == 1 & bb == 1 & statin == 1))), by = id]
q3 <- all_three_days[, sum(days_all_three) / (.N * one_year) * 100]
cat(sprintf("Q3: patients took all 3 medications on %.1f%% of first-year days\n", q3))

# Q4: linear regression of one-year statin adherence on baseline factors.
statin_adherence <- merge(one_year_adherence("statin"), baseline, by = "id")
statin_model <- lm(adherence ~ diabetes + age + gender + region + baseline.condition,
                   data = statin_adherence)
print(summary(statin_model))
q4 <- coef(statin_model)[["diabetes"]]
cat(sprintf("Q4: diabetes coefficient for statin adherence = %.3f\n", q4))

# Whether each patient filled a medication within the first two weeks
# (any record starting before day 14 with the medication possessed).
two_weeks <- 14
filled_early <- function(med) {
  adherence[, .(filled = any(t1 < two_weeks & get(med) == 1)), by = id]
}

# Q5: percentage of all patients who filled a beta blocker within 2 weeks.
bb_early <- filled_early("bb")
q5 <- bb_early[, mean(filled) * 100]
cat(sprintf("Q5: %.1f%% of patients filled a beta blocker within 2 weeks\n", q5))

# Q6: age of patients who did vs. did not fill a statin within 2 weeks.
statin_early <- merge(filled_early("statin"), baseline, by = "id")
print(statin_early[, .(mean_age = mean(age), n = .N), by = filled])
statin_age_test <- t.test(age ~ filled, data = statin_early)
print(statin_age_test)
cat(sprintf("Q6: mean age %.2f (filled) vs %.2f (not filled), p-value = %.3g\n",
            statin_early[filled == TRUE, mean(age)], statin_early[filled == FALSE, mean(age)],
            statin_age_test$p.value))

# Q7: logistic regression of initiating an ACE inhibitor within 2 weeks.
ace_early <- merge(filled_early("ace"), baseline, by = "id")
ace_model <- glm(filled ~ age + gender + region + diabetes + baseline.condition,
                 family = binomial, data = ace_early)
print(summary(ace_model))
q7 <- exp(coef(ace_model)[["age"]])
cat(sprintf("Q7: odds ratio for 1 additional year of age = %.3f\n", q7))

# Q8: among patients who filled a statin within 2 weeks, the average number
# of days until that first statin fill (start of the first statin interval).
first_statin <- adherence[statin == 1, .(first_fill_day = min(t1)), by = id]
q8 <- first_statin[first_fill_day < two_weeks, mean(first_fill_day)]
cat(sprintf("Q8: average days to first statin fill = %.2f\n", q8))

# Q9: effect of initiating a beta blocker within 2 weeks on beta blocker
# adherence over the following year, i.e. the window [14, 379).
window_start <- two_weeks
window_end   <- two_weeks + one_year

bb_window_ids <- followup[followup_days >= window_end, id]
bb_window <- adherence[id %in% bb_window_ids]
bb_window[, overlap := pmax(0, pmin(t2, window_end) - pmax(t1, window_start))]
bb_window_adherence <- bb_window[, .(adherence = sum(overlap * bb) / one_year), by = id]

bb_initiated <- bb_early[, .(id, initiated = as.integer(filled))]
bb_data <- merge(merge(bb_window_adherence, bb_initiated, by = "id"), baseline, by = "id")
bb_model <- lm(adherence ~ age + gender + region + diabetes + baseline.condition + initiated,
               data = bb_data)
print(summary(bb_model))
q9 <- coef(bb_model)[["initiated"]]
cat(sprintf("Q9: initiated coefficient for beta blocker adherence = %.3f (n = %d)\n",
            q9, nrow(bb_data)))

# Q10: length of the first continuous ACE inhibitor episode.
# Starts at the first interval with ace = 1; ends at the first later interval
# with ace = 0, or at the end of follow-up if no such interval exists.
first_episode <- function(dat, med) {
  dat[order(id, t1), {
    filled_rows <- which(get(med) == 1)
    if (length(filled_rows) == 0) NULL else {
      start <- t1[filled_rows[1]]
      gap_rows <- which(get(med) == 0 & t1 > start)
      end <- if (length(gap_rows) > 0) t1[gap_rows[1]] else max(t2)
      .(duration = end - start)
    }
  }, by = id]
}

ace_episode <- first_episode(adherence, "ace")
q10 <- mean(ace_episode$duration)
cat(sprintf("Q10: mean first continuous ACE duration = %.2f days (n = %d)\n",
            q10, nrow(ace_episode)))
