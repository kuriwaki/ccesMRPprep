# Written by Codex

test_that("cumulative downloads prefer exact matches and fall back within format", {
  files <- list(
    list(label = "cumulative_2006-2025.dta", dataFile = list(id = 1L)),
    list(label = "cumulative_2006-2025.feather", dataFile = list(id = 2L))
  )
  local_mocked_bindings(dataset_files = function(...) files, .package = "ccesMRPprep")

  resolve <- function(filename) {
    dataverse_file_request(filename, "doi:10.7910/DVN/II2DB6",
                           "dataverse.harvard.edu", "12.0", "none")$url
  }
  expect_match(resolve("cumulative_2006-2024.dta"), "/1$")
  expect_match(resolve("cumulative_2006-2024.feather"), "/2$")

  files[[3]] <- list(label = "cumulative_2006-2024.dta", dataFile = list(id = 3L))
  expect_match(resolve("cumulative_2006-2024.dta"), "/3$")
  expect_error(resolve("cumulative_2006-2023.dta"), "found 2")

  files[[3]]$label <- "cumulative_2006-2027_backup.dta"
  for (label in c("ces_cumulative_2006-2027.dta", "cces_cumulative_2006-2028.dta")) {
    files[[1]]$label <- label
    expect_match(resolve("cumulative_2006-2024.dta"), "/1$")
  }
  for (label in c("CES_cumulative_2006-2027.dta", "ces cumulative_2006-2027.dta",
                  "cumulative_2006_2027.dta", "cumulative_2006-27.dta")) {
    files[[1]]$label <- label
    expect_error(resolve("cumulative_2006-2024.dta"), "found 0")
  }
})
