library(here)

# Load data
df_all = read.csv(here("data", "clean", "final_data.csv"))
df = read.csv(here("data", "clean", "final_data_ranked.csv"))

df_all$rate_per_1000 = 1000 * df_all$total_incidents / df_all$pop_2020
df$rate_per_1000 = 1000 * df$total_incidents / df$pop_2020

years = 2016:2022

yearly_all = colSums(df_all[, paste0("y", years)])
city_yearly_rate = 1000 * yearly_all / sum(df_all$pop2020)

plot(years, city_yearly_rate, type = "b",
     ylim = c(0, max(city_yearly_rate)),
     xlab = "Year", ylab = "Violent incidents per 1,000 residents",
     main = "Citywide violent crime rate, 2016 to 2022")