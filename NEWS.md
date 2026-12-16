# ccesMRPprep 0.1.17

* `get_cces_dataverse("cumulative")` now finds the Stata or Feather file in the requested Dataverse version when the ending year or optional `cces_` or `ces_` prefix changes (#35).
* `get_acs_race_cells()` estimates adult voting-district populations by age and sex in four mutually exclusive race and Hispanic-origin groups (#32). It splits each district's Black–Hispanic overlap across age and sex by raking to the 2020 Census national pattern. `dataset = "acs1"` requests one-year estimates, and `asian = TRUE` adds a non-Hispanic Asian alone group, split from Hispanic Asian adults the same way.
* `get_acs_cces()` warns when the request includes the complete `acscodes_age_sex_race` vector. Its raw Census counts overlap for Hispanic respondents who identify with a race other than White alone.

# ccesMRPprep 0.1.16

* Update dataverse paths for cumulative
* `get_cces_dataverse()` gains a `cache` argument (default `TRUE`) that resolves `:latest` to the concrete latest released version so the download is cached on disk, and reports the version being used via a CLI message (#28)

# ccesMRPprep 0.1.15
* Update dataverse paths for 2025 

# ccesMRPprep 0.1.14

* Add 2024 election data to cd_info_2024
* Update dataverse paths for cumulative and 2024
* Add versions argument for get_cces_dataverse

# ccesMRPprep 0.1.13

* Add 2022, 2024, 2006, and 2012 daily kos cd data
* Fix minor error where pct values in cd_info from 2006-2012, 2022-2024 were not using two-party voteshare
* cd_info now distinguishes between total votes including third party (`presvotes_total`) and D+R votes (`presvotes_DR`)

# ccesMRPprep 0.1.12

* Add 2021, 2022, and 2023 to cces_dv_ids
* Add 2022 validated vote and 2023 cumulative name update to cces_dv_ids

# ccesMRPprep 0.1.11

* Add CD-level analyses

# ccesMRPprep 0.1.10

* Separate out the synth_functions to synthjoint package (#9)

# ccesMRPprep 0.1.9

* Overwrite cd_info so it uses two party vote (it makes a big difference in Utah in 2016). Add 2016 and 2020 lines too.
* Allow ACS up to 2019 or error out on unavailable years
* Update get_cces_dataverse to 2020 CES with validated vote
* Add option to make White Hispanics as "Hispanics" and make it a default; same for Black Hispanics (806beb2)

# ccesMRPprep 0.1.8.1

* Fix to wrong values in get_acs_cvap (#7)

# ccesMRPprep 0.1.8

* Introduce `synth_prod()`, `synth_mlogit()`, `synth_smoothfix()`
* Add New York data as a third sample (`acs_NY`, `cc18_NY`, `elec_NY`)
* Add option for states in `get_acs()`

# ccesMRPprep 0.1.7

* Rename `get_cces_dv` to  `get_cces_dataverse()`
* Use CRAN version of dataverse (#3)
* Change formula notation in `build_counts` and `cces_join_slim` to (y ~ x) instead of `yes | trials(n_response)`

# ccesMRPprep 0.1.6

* Update `cces_dv_ids` link to new Dataverse versions (1ac26f993aa88e343ad686175d885c88f393e3ca)
* Make Native American a proper category (1f6d8d0b08d5b2e5afb196150b8f79cc54209957)
* Add a CPS vignette (c64528ee96f136b592c128e7424eab2bea0e9fc8)

# ccesMRPprep 0.1.5

* Change default to ACS-1yr instead of ACS-5yr, since the Census ACS-5 yr should not be used if we want to prioritize recent values (ad30b4c6e181833801ab0604da69849e493e7c57). I guess ACS-5yrs do not up weight more recent years. 
* Use Crunch terminology of names and values for the labels (ce08f874d211bcc89c9ad9a379b039144d50dbba)

# ccesMRPprep 0.1.4

* allow for different names and additional variables in count, get_cces_question, cces_join_slim (a59ad9b105255927365cd59162fc1a4ba4ec1188, a59ad9b105255927365cd59162fc1a4ba4ec1188)

# ccesMRPprep 0.1.3

* Change default so that age gets replaced to bins in `ccc_std_demographics` 
* treat Don't knows as NA in `yesno_to_binary`

# ccesMRPprep 0.1.2

* Sample CCES 2018
* Derived Variables Vignette
* More sample questions


# ccesMRPprep 0.1.1

* Added a `NEWS.md` file to track changes to the package.

