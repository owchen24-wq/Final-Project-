

library(here)

# Load data and find rate
df = read.csv(here("data", "clean", "final_data.csv"))
df$rate_per_1000 = 1000 * df$total_incidents / df$pop_2020


# unfilterd boxplot
boxplot(df$rate_per_1000,
        horizontal = TRUE,
        log = "x",
        col = "gray85",
        xlab = "Violent incidents per 1000 residents[ LOG SCALE] ",
        main = "Neighborhood violent crime rates, 2016 to 2022")

# Added to my clean folder in final project
dev.copy(png, here("data", "clean", "boxplot_all.png"), width = 1800, height = 900, res = 300)
dev.off()


# load data
df_all = read.csv(here("data", "clean", "final_data.csv"))
df_all$rate_per_1000 = 1000 * df_all$total_incidents / df_all$pop_2020

# Keep only neighborhoods with 1,000+ residents
df <- df_all[df_all$pop_2020 >= 1000, ]


write.csv(df, here("data", "clean", "final_data_ranked.csv"), row.names = FALSE)


# Boxplot of neighborhood rates (excluding unstable counts)
boxplot(df$rate_per_1000,
        horizontal = TRUE,
        
        col = "gray85",
        xlab = "Violent incidents per 1000 residents ",
        main = "Neighborhood violent crime rates( filtered), 2016 to 2022")

# save to clean folder
dev.copy(png, here("data", "clean", "boxplot_filtered.png"), width = 1800, height = 900, res = 300)
dev.off()