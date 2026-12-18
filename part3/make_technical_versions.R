# Part 3: build the technical versions of the Part 2 reports, which show all code.
# The Part 2 .Rmd files are left unchanged: each one is copied, its setup chunk is
# switched to echo = TRUE, and the copy is knitted into this folder.
# Run from the repository root or the part3 folder: Rscript make_technical_versions.R

report.names <- c("Medication Adherence -- Report",
                  "Medication Adherence -- Independent Investigation")
hidden.code <- "knitr::opts_chunk$set(echo = FALSE"
shown.code <- "knitr::opts_chunk$set(echo = TRUE"

# Find the Part 2 folder and this folder, whichever one we are run from.
part2.dir <- c("part2", "../part2")
part2.dir <- part2.dir[dir.exists(part2.dir)][1]
if(is.na(part2.dir)) stop("Cannot find the part2 folder. Run this script from the repository root or from part3.")
part3.dir <- file.path(dirname(normalizePath(part2.dir)), "part3")

make.technical.version <- function(report.name){
  source.file <- file.path(part2.dir, paste0(report.name, ".Rmd"))
  source.lines <- readLines(source.file)
  if(!any(grepl(hidden.code, source.lines, fixed = TRUE))) stop("No echo = FALSE setup line in ", source.file)

  technical.file <- file.path(part3.dir, paste0(report.name, " -- Technical Version.Rmd"))
  writeLines(sub(hidden.code, shown.code, source.lines, fixed = TRUE), technical.file)
  on.exit(file.remove(technical.file))

  rmarkdown::render(technical.file, output_file = paste0(report.name, " -- Technical Version.html"),
                    output_dir = part3.dir, knit_root_dir = part3.dir, quiet = TRUE)
}

invisible(lapply(report.names, make.technical.version))
