# New England Electricity Demand

DS5110 project analyzing hourly ISO New England electricity demand, 2019–2025.

| Folder | Analysis | Author |
|---|---|---|
| `temperature_demand/` | Temperature vs. demand | Chih Fan Chen |
| `daily_load_shape/` | Daily load shape | Yu Ting Chen |
| `seasonal_patterns/` | Seasonal and weekly peak demand | Ayaulym |
| `linear_regression/` | Linear regression forecast | Jiarui Zhou |
| `xgboost/` | XGBoost vs. baseline, next-day hourly demand | Ishan Rai |

Each folder holds an `.Rmd` and its knitted PDF.

## Setup

```r
install.packages(c("tidyverse", "parsnip", "xgboost", "rmarkdown"))
tinytex::install_tinytex()  # LaTeX, for PDF output
```

## Data

`data/` is not in git. Build it from the repo root:

```sh
Rscript data_processing.R
```

This downloads EIA-930 demand and ISO day-ahead forecasts, plus Open-Meteo observed and forecast weather
(~600 MB on first run, cached in `data/raw/`), and writes `data/isne_hourly.csv`.

## Knit

Knit any `.Rmd` in RStudio, or:

```sh
Rscript -e 'rmarkdown::render("xgboost/xgboost_vs_baseline.Rmd")'
```
