# New England Electricity Demand

DS5110 project analyzing hourly ISO New England electricity demand, 2019–2025.

## Project Abstract

Grid operators are required to forecast energy demand for the next day so that energy generation can be scheduled. This project analyzes hourly electricity demand in the region of New England from 2019 to 2025 and designs models to forecast next day hourly demand. These energy forecasts are compared against ISO New England’s (ISO-NE) published forecasts. The models used in this project leverage demand data from EIA-930 combined with weather related data from the Open-Meteo API as input for prediction.

Exploratory analysis reveals a U-shaped relationship between temperature and demand. Furthermore, it is revealed that the midday share of daily demand declined over the years from 2019 to 2025, which is consistent with the growth of rooftop solar. We also noticed that daily peaks are highest in July, while weekends and holidays have lower peaks than weekdays, especially in summer. XGBoost and Linear regression models were trained on 2019-2023 data and tested on 2024-2025 data. When tested using real world conditions (where only forecasted weather data is available) XGBoost achieved a MAPE of 4.91% and linear regression 6.20%. Under ideal conditions (with observed weather data and solar) the linear regression model (4.07%) marginally outperformed the XGBoost model (4.29%). Both the models outperformed ISO-NE only in early morning hours, and underperformed in most experiments, which was expected.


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
