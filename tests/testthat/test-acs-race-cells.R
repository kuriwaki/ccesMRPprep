# Written by Codex

test_that("each age-sex cell counts 100 people once, with or without Asian separated", {
  local_mocked_bindings(get_acs = function(variables, ...) {
    # Put each age group's counts on its first ACS line, zero elsewhere.
    line <- as.integer(sub(".*_", "", variables))
    table <- sub("_.*", "", variables)
    first_lines <- c(3:7, 9, 11, 12, 14, 18:22, 24, 26, 27, 29)
    race <- c(B01001A = 40, B01001B = 30, B01001D = 15, B01001H = 35, B01001I = 25)
    estimate <- dplyr::case_when(
      table %in% names(race) & line %in% first_lines ~ unname(race[table]),
      table %in% c("B01001", "B15001") ~ 100,
      variables == "B03002_014" ~ 180,
      variables == "B03002_016" ~ 54,
      TRUE ~ 0
    )
    data.frame(GEOID = "0200", variable = variables, estimate = estimate)
  }, .package = "ccesMRPprep")

  four <- get_acs_race_cells(2024)
  five <- get_acs_race_cells(2024, dataset = "acs1", asian = TRUE)
  expect_equal(four$count[four$race == "Black"], five$count[five$race == "Black"])
  expect_equal(nrow(four), 40L)
  expect_equal(nrow(five), 50L)
  for (cells in list(four, five)) {
    expect_equal(unique(cells$cd), "AK-01")
    expect_equal(cells$count[cells$race == "Hispanic"], rep(25, 10))
    expect_equal(as.numeric(tapply(cells$count, cells[c("age", "female")], sum)), rep(100, 10))
  }
})

test_that("the district total fixes the overlap, including structural zeros", {
  overlap <- function(target) {
    allocate_overlap(c(9, 6, 0, 3), c(8, 5, 3, 3), c(13, 21, 5, 3), target)
  }
  expect_equal(overlap(11), c(6, 2, 0, 3))
  expect_error(overlap(17))
})
