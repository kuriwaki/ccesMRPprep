# Written by Codex

#' Adult ACS population by district, age, sex and mutually exclusive race
#'
#' @param year ACS release year, which also determines district boundaries.
#' @param states State abbreviations or FIPS codes. Defaults to all 50 states.
#' @param dataset Five-year (`"acs5"`) or one-year (`"acs1"`) estimates.
#'   The function stops and names districts with suppressed cells.
#' @param asian Separate non-Hispanic Asian alone adults from Other.
#' @returns One row per `cd` (01 for at-large), `age` (five adult groups),
#'   `female` (0 or 1) and `race`, with a possibly fractional `count`.
#'   Hispanic includes every race. White, Black and optional Asian each
#'   count non-Hispanic adults of that race alone. Other is the remainder.
#' @details ACS table B03002 reports the Black–Hispanic overlap for all ages
#'   combined. We distribute it across age and sex using national 2020 Census
#'   odds ratios among people outside White alone, scaled by one factor per
#'   district to match its total. For Asian adults we repeat the calculation
#'   after excluding Black alone too. Children are removed after allocation.
#' @seealso [get_acs_cces()], [acscodes_age_sex_race]
#' @examples
#' \dontrun{
#' get_acs_race_cells(year = 2024, states = "PA")
#' }
#' @export
get_acs_race_cells <- function(year = 2018, states = NULL, dataset = "acs5", asian = FALSE) {
  stopifnot(dataset %in% c("acs1", "acs5"), isTRUE(asian) || isFALSE(asian))
  lookup <- race_cell_codes(asian)
  # B03002 counts Hispanic people of each race alone, including children.
  overlaps <- c("B03002_014", if (asian) "B03002_016")
  fetch_state <- function(state) {
    get_acs(geography = "congressional district", state = state, year = year,
            survey = dataset, variables = c(lookup$variable, overlaps))
  }
  raw <- if (is.null(states)) fetch_state(NULL) else bind_rows(lapply(unique(states), fetch_state))
  estimates <- raw |>
    mutate(st_fips = as.integer(str_sub(.data$GEOID, 1, 2))) |>
    inner_join(select(ccesMRPprep::states_key, "st_fips", "st"),
               by = "st_fips", relationship = "many-to-one") |>
    filter(.data$st %in% datasets::state.abb, !stringr::str_ends(.data$GEOID, "ZZ")) |>
    transmute(cd = str_c(.data$st, "-", recode(str_sub(.data$GEOID, 3, 4), `00` = "01")),
              variable = .data$variable, estimate = .data$estimate)

  suppressed <- unique(estimates$cd[is.na(estimates$estimate)])
  if (length(suppressed)) {
    stop("The ACS (", dataset, ") suppresses required cells in ",
         paste(suppressed, collapse = ", "), ". Try the five-year ACS.", call. = FALSE)
  }
  stopifnot(nrow(estimates) > 0, all(estimates$estimate >= 0),
            !anyDuplicated(estimates[c("cd", "variable")]),
            all(table(estimates$cd) == nrow(lookup) + length(overlaps)))

  # Match the district overlap totals to the age-sex margins.
  totals <- estimates |>
    filter(.data$variable %in% overlaps) |>
    tidyr::pivot_wider(names_from = "variable", values_from = "estimate")
  cells <- estimates |>
    inner_join(lookup, by = "variable", relationship = "many-to-one") |>
    summarize(count = sum(.data$estimate), .by = c("cd", "age", "female", "measure")) |>
    tidyr::pivot_wider(names_from = "measure", values_from = "count") |>
    left_join(totals, by = "cd", relationship = "many-to-one") |>
    left_join(race_seed, by = c("age", "female"), relationship = "many-to-one")

  # Remove White alone first. Its Hispanic overlap is observed directly.
  counts <- cells |>
    mutate(
      remaining = .data$total - .data$white_alone,
      hispanic_left = .data$Hispanic - (.data$white_alone - .data$White),
      black_hispanic = allocate_overlap(.data$black_alone, .data$hispanic_left,
        .data$remaining, .data$B03002_014, .data$black_seed),
      Black = .data$black_alone - .data$black_hispanic,
      Asian = if (asian) .data$asian_alone - allocate_overlap(
        .data$asian_alone, pmax(0, .data$hispanic_left - .data$black_hispanic),
        .data$remaining - .data$black_alone, .data$B03002_016, .data$asian_seed
      ) else 0,
      Other = .data$total - .data$White - .data$Hispanic - .data$Black - .data$Asian,
      .by = "cd"
    )
  stopifnot(all(counts$Other >= -1e-8))

  ages <- levels(haven::as_factor(ccesMRPprep::age5_key$age))
  races <- c("White", "Black", "Hispanic", if (asian) "Asian", "Other")
  counts |>
    filter(.data$age %in% ages) |>
    select("cd", "age", "female", all_of(races)) |>
    tidyr::pivot_longer(all_of(races), names_to = "race", values_to = "count") |>
    mutate(age = factor(.data$age, levels = ages), race = factor(.data$race, levels = races),
           count = pmax(0, .data$count))
}

# Age and sex margins ----
race_cell_codes <- function(asian) {
  tables <- c(B01001A = "white_alone", B01001B = "black_alone",
              B01001H = "White", B01001I = "Hispanic", if (asian) c(B01001D = "asian_alone"))
  # Adult totals come from B15001. B01001 and its race tables give four
  # child age groups starting at line 3 for males and 27 or 18 for females.
  ccesMRPprep::acscodes_df |>
    mutate(source = sub("_.*", "", .data$variable)) |>
    filter(.data$source %in% c(names(tables), "B01001", "B15001")) |>
    mutate(
      offset = case_when(.data$female == 0 ~ 2L, .data$source == "B01001" ~ 26L, TRUE ~ 17L),
      child = match(as.integer(str_sub(.data$variable, -3)) - .data$offset, 1:4),
      age = case_when(
        .data$source == "B15001" & is.na(.data$educ) ~ as.character(as_factor(.data$age_5)),
        .data$source == "B15001" ~ NA_character_,
        !is.na(.data$child) ~ seed_ages[.data$child],
        .data$source != "B01001" ~ as.character(as_factor(.data$age_10))
      ),
      measure = coalesce(unname(tables[.data$source]), "total")
    ) |>
    filter(!is.na(.data$age)) |>
    select("variable", "female", "age", "measure")
}

# National log odds ratios from the 2020 Census, by sex and age.
# See data-raw/create_black-hispanic-seed.R for the source tables.
seed_ages <- c("Under 5 years", "5 to 9 years", "10 to 14 years", "15 to 17 years", "18 to 24 years",
               "25 to 34 years", "35 to 44 years", "45 to 64 years", "65 years and over")
race_seed <- tibble(
  age = rep(seed_ages, 2), female = rep(0:1, each = 9),
  black_seed = c(-3.13, -3.28, -3.41, -3.55, -3.64, -3.77, -4.14, -4.50, -4.45,
                 -3.15, -3.29, -3.40, -3.53, -3.56, -3.59, -3.92, -4.33, -4.47),
  asian_seed = c(-4.23, -4.46, -4.53, -4.74, -5.09, -5.45, -5.81, -5.93, -5.98,
                 -4.22, -4.45, -4.56, -4.72, -4.95, -5.28, -5.70, -5.83, -5.96)
)

# Allocate Hispanic overlap within a district ----
allocate_overlap <- function(race, hispanic, population, district_overlap,
                             log_odds_seed = 0) {
  # In each age-sex cell, race and Hispanic totals bound the overlap.
  seed <- rep_len(log_odds_seed, length(race))
  stopifnot(all(is.finite(c(race, hispanic, population, seed))),
            all(race >= 0 & race <= population),
            all(hispanic >= 0 & hispanic <= population))
  lower <- pmax(0, race + hispanic - population)
  upper <- pmin(race, hispanic)
  target <- unique(district_overlap)
  stopifnot(length(target) == 1L, target >= sum(lower), target <= sum(upper))
  if (target == sum(lower)) return(lower)
  if (target == sum(upper)) return(upper)

  # Find one district multiplier for the seed odds ratios so that the
  # estimated overlaps sum to the all-age count from B03002.
  free <- upper > lower
  race_left <- race[free] - lower[free]
  hispanic_left <- hispanic[free] - lower[free]
  opposite <- abs(population[free] - race[free] - hispanic[free])
  overlap <- function(log_odds_ratio) {
    odds <- exp(log_odds_ratio + seed[free])
    # Solve odds * (race_left - x) * (hispanic_left - x) = x * (opposite + x)
    # for x, the overlap in excess of the lower bound.
    linear <- opposite + odds * (race_left + hispanic_left)
    discriminant <- opposite^2 + 2 * opposite * odds * (race_left + hispanic_left) +
      (odds * (race_left - hispanic_left))^2 + 4 * odds * race_left * hispanic_left
    result <- lower
    result[free] <- lower[free] +
      2 * odds * race_left * hispanic_left / (linear + sqrt(discriminant))
    result
  }
  log_odds <- stats::uniroot(function(x) sum(overlap(x)) - target,
                              interval = c(-60, 60), tol = 1e-12)$root
  result <- pmin(upper, pmax(lower, overlap(log_odds)))
  stopifnot(abs(sum(result) - target) < 1e-5)
  result
}
