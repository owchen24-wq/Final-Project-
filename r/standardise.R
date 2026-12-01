library(here)

# load data
df_all = read.csv(here("data", "clean", "final_data.csv"))
df = read.csv(here("data", "clean", "final_data_ranked.csv"))
print( df)
df_all$rate_per_1000 = 1000 * df_all$total_incidents / df_all$pop_2020
df$rate_per_1000 = 1000 * df$total_incidents / df$pop_2020

years = 2016:2022

yearly_all = colSums(df_all[, paste0("y", years)])

city_yearly_rate = 1000 * yearly_all / sum(df_all$pop_2020)

plot(years, city_yearly_rate, type = "b",
     ylim = c(0, max(city_yearly_rate)),
     xlab = "Year", ylab = "Voilent incidents per 1,000 residents",
     main = "Citywide violent crime rate, 2016 to 2022")

counts = as.matrix(df[, paste0("y", years)])
dev.copy(png, here("data", "clean", "trend_plot.png"), width = 1400, height = 1100, res = 300)
dev.off()

city_fit = lm(city_yearly_rate ~ years)

print(city_fit)
cat("slope per year:", coef(city_fit)[2], "\n")
cat("Relative trend (slope / mean rate):", coef(city_fit)[2] / mean(city_yearly_rate), "\n")

rates = 1000 * counts / df$pop_2020
#getz all the slopes from matrix rows

df$trend = apply(rates, 1, function(r) coef(lm(r ~ years))[2] / mean(r))
# function for standardizing ranks
pct = function(x) (rank(x) - 1) / (length(x) - 1)

df$level_score = 100 * (1 - pct(df$rate_per_1000))
df$trend_score = 100 * (1 - pct(df$trend))
# weighing scale
df$safety = 0.7 * df$level_score + 0.3 * df$trend_score
out = df[order(-df$safety), c("neighborhood", "rate_per_1000", "trend", "level_score", "trend_score", "safety")]

write.csv(out, here("data", "clean", "Real_final_data_ranked_with_score.csv"), row.names = FALSE)


cols = c("neighborhood", "rate_per_1000", "trend", "safety")


top10 = out[1:10, cols]
top10$rank = 1:10


bottom10 = out[order(out$safety), ][1:10, cols]
bottom10$rank = nrow(out):(nrow(out) - 9)


top10$trend = round(100 * top10$trend, 1)
bottom10$trend = round(100 * bottom10$trend, 1)
top10$rate_per_1000 = round(top10$rate_per_1000, 1)
bottom10$rate_per_1000 = round(bottom10$rate_per_1000, 1)
top10$safety = round(top10$safety, 1)
bottom10$safety = round(bottom10$safety, 1)
#rename
top10 = top10[, c("rank", "neighborhood", "rate_per_1000", "trend", "safety")]
bottom10 = bottom10[, c("rank", "neighborhood", "rate_per_1000", "trend", "safety")]
names(top10) = c("Rank", "Neighborhood", "Rate per 1,000", "Trend (% per year)", "Safety score")
names(bottom10) = names(top10)

print(top10, row.names = FALSE)
print(bottom10, row.names = FALSE)

write.csv(top10, here("data", "clean", "table3_top10.csv"), row.names = FALSE)
write.csv(bottom10, here("data", "clean", "table4_bottom10.csv"), row.names = FALSE)
