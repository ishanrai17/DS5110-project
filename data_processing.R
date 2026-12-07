# Build the hourly ISO New England dataset used by xgboost_vs_baseline.Rmd: EIA-930
# demand and ISO's day-ahead forecast, plus observed weather and archived 2-day-ahead
# weather forecasts from Open-Meteo.
#
# Run from the project/ folder:  Rscript data_processing.R
# Output: data/isne_hourly.csv  (raw downloads are cached in data/raw/)

library(tidyverse)
options(timeout = 600)  # EIA files are ~45 MB each; default timeout is 60s

years <- 2019:2025
dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)

# 1. EIA-930 six-month BALANCE files ------------------------------------------

periods <- expand_grid(year = years, half = c("Jan_Jun", "Jul_Dec"))
urls <- glue::glue("https://www.eia.gov/electricity/gridmonitor/sixMonthFiles/",
                   "EIA930_BALANCE_{periods$year}_{periods$half}.csv")
eia_files <- file.path("data/raw", basename(urls))

walk2(urls, eia_files, \(u, dest) {
  if (!file.exists(dest)) {
    message("Downloading ", basename(dest))
    download.file(u, dest, mode = "wb", quiet = TRUE)
  }
})

eia_cols <- c("Balancing Authority", "UTC Time at End of Hour", "Demand Forecast (MW)",
              "Demand (MW)", "Demand (MW) (Adjusted)", "Net Generation (MW)")

isne <- map(eia_files, \(f) {
  data.table::fread(f, select = eia_cols, colClasses = "character", showProgress = FALSE) |>
    as_tibble() |>
    filter(`Balancing Authority` == "ISNE")
}) |>
  list_rbind() |>
  transmute(
    utc_time = mdy_hms(`UTC Time at End of Hour`, tz = "UTC"),
    demand = coalesce(parse_number(`Demand (MW) (Adjusted)`), parse_number(`Demand (MW)`)),
    iso_forecast = parse_number(`Demand Forecast (MW)`),
    net_generation = parse_number(`Net Generation (MW)`)
  ) |>
  distinct(utc_time, .keep_all = TRUE) |>
  arrange(utc_time)

message("EIA rows for ISNE: ", nrow(isne))

# 2. Hourly weather (Open-Meteo, no API key needed) ---------------------------

# One city per state, weighted by approximate share of New England electricity load
cities <- tribble(
  ~city,        ~lat,  ~lon,   ~weight,
  "Boston",     42.36, -71.06, 0.45,
  "Hartford",   41.76, -72.67, 0.25,
  "Providence", 41.82, -71.41, 0.07,
  "Manchester", 42.99, -71.46, 0.09,
  "Portland",   43.66, -70.26, 0.09,
  "Burlington", 44.48, -73.21, 0.05
)

# Save a URL's hourly data as a CSV, unless that file already exists
download_hourly <- function(url, file) {
  if (!file.exists(file)) {
    message("Downloading ", file)
    jsonlite::fromJSON(url)$hourly |> as_tibble() |> write_csv(file)
    Sys.sleep(1)  # be polite to the free API
  }
}

# Read the six city files (in the same order as `cities`) and average them for
# each hour, weighted by each city's share of load
average_cities <- function(files) {
  read_csv(files, id = "file", show_col_types = FALSE) |>
    mutate(weight = cities$weight[match(file, files)]) |>
    rename(utc_time = time) |>
    group_by(utc_time) |>
    summarise(across(-c(file, weight), \(x) weighted.mean(x, weight, na.rm = TRUE)))
}

units <- "&timezone=GMT&temperature_unit=fahrenheit&wind_speed_unit=mph"

# Observed weather from the historical archive
observed_urls <- glue::glue(
  "https://archive-api.open-meteo.com/v1/archive",
  "?latitude={cities$lat}&longitude={cities$lon}",
  "&start_date=2019-01-01&end_date=2025-12-31",
  "&hourly=temperature_2m,dew_point_2m,cloud_cover,wind_speed_10m,shortwave_radiation",
  units)
observed_files <- paste0("data/raw/weather_", cities$city, ".csv")
walk2(observed_urls, observed_files, download_hourly)

weather <- average_cities(observed_files) |>
  # Solar irradiance (W/m^2) proxies behind-the-meter rooftop solar output
  rename(temp = temperature_2m, dew_point = dew_point_2m, wind_speed = wind_speed_10m,
         solar = shortwave_radiation)

# Forecasts as issued 2 days earlier (Previous Runs API). JMA is the model with
# archived runs back to 2019; it has no solar irradiance forecast.
forecast_urls <- glue::glue(
  "https://previous-runs-api.open-meteo.com/v1/forecast",
  "?latitude={cities$lat}&longitude={cities$lon}",
  "&start_date=2019-01-01&end_date=2026-01-01&models=jma_seamless",
  "&hourly=temperature_2m_previous_day2,dew_point_2m_previous_day2,",
  "cloud_cover_previous_day2,wind_speed_10m_previous_day2",
  units)
forecast_files <- paste0("data/raw/forecast_weather_", cities$city, ".csv")
walk2(forecast_urls, forecast_files, download_hourly)

weather_fc <- average_cities(forecast_files) |>
  rename(temp_fc = temperature_2m_previous_day2,
         dew_point_fc = dew_point_2m_previous_day2,
         cloud_cover_fc = cloud_cover_previous_day2,
         wind_speed_fc = wind_speed_10m_previous_day2)

# 3. Join and save -------------------------------------------------------------

isne_hourly <- isne |>
  left_join(weather, by = "utc_time") |>
  left_join(weather_fc, by = "utc_time")

write_csv(isne_hourly, "data/isne_hourly.csv")
message("Wrote data/isne_hourly.csv: ", nrow(isne_hourly), " hourly rows, ",
        format(min(isne_hourly$utc_time)), " to ", format(max(isne_hourly$utc_time)))
