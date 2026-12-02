

import os
import requests
import pandas as pd
import sqlite3

# ---------------------------------------------------------------- download
URL = "https://data.wprdc.org/datastore/dump/5202679a-d243-402e-b82a-63189995a942"
RAW = "data/raw/neighborhood_311.csv"

os.makedirs("data/raw", exist_ok=True)
os.makedirs("data/clean", exist_ok=True)

if not os.path.exists(RAW):                 # don't re-download if we already have it
    print("downloading 311 data...")
    a = requests.get(URL, timeout=120)
    a.raise_for_status()
    with open(RAW, "wb") as f:
        f.write(a.content)

df = pd.read_csv(RAW, low_memory=False)
df.columns = [c.strip().lower() for c in df.columns]   # be safe about header case
print("311 rows, cols:", df.shape)

# ---------------------------------------------------------------- clean
# drop requests with no neighborhood (can't place them on the map)
df = df.dropna(subset=["neighborhood"])
df["neighborhood"] = df["neighborhood"].str.strip()

# drop exact duplicate cases if an id column is present
for id_col in ("case_number", "unique_id"):
    if id_col in df.columns:
        df = df.drop_duplicates(subset=[id_col])
        break

print("311 rows with a neighborhood:", len(df))

# count requests per neighborhood
counts = (df.groupby("neighborhood").size()
            .reset_index(name="requests_311"))

# ---------------------------------------------------------------- join population
pop = pd.read_csv("data/clean/population.csv")
pop.columns = [c.strip() for c in pop.columns]
pop = pop.rename(columns={"2020_Total_Population": "pop_2020"})

m = counts.merge(pop, left_on="neighborhood", right_on="Neighborhood", how="inner")
m = m.drop(columns=["Neighborhood"])        # keep one neighborhood column
m = m[m["pop_2020"] >= 1000].copy()         # same small-neighborhood filter as the crime side
m["requests_per_1000"] = 1000 * m["requests_311"] / m["pop_2020"]

m[["neighborhood", "pop_2020", "requests_311", "requests_per_1000"]].to_csv(
    "data/clean/neighborhood_311_rates.csv", index=False)

con = sqlite3.connect("project.db")
m.to_sql("requests_311", con, if_exists="replace", index=False)
con.close()
print("neighborhoods scored on 311:", len(m))

# ---------------------------------------------------------------- combine with safety
# the R script already produced a 0-100 safety score per neighborhood
SAFETY = "data/clean/Real_final_data_ranked_with_score.csv"
if os.path.exists(SAFETY):
    safe = pd.read_csv(SAFETY)[["neighborhood", "safety"]]

    both = m.merge(safe, on="neighborhood", how="inner")

    # turn the 311 rate into a 0-100 "upkeep" score: fewer complaints = higher.
    # percentile rank so it is on the same scale as the safety score.
    r = both["requests_per_1000"].rank()
    both["upkeep_score"] = 100 * (1 - (r - 1) / (len(both) - 1))

    # best overall = mostly safety, with upkeep as a tie-breaker
    both["overall"] = 0.7 * both["safety"] + 0.3 * both["upkeep_score"]

    out = both.sort_values("overall", ascending=False)
    out = out[["neighborhood", "pop_2020", "requests_per_1000",
               "upkeep_score", "safety", "overall"]]
    out.to_csv("data/clean/best_neighborhood_overall.csv", index=False)

    print("\nBest neighborhoods (safety + 311 upkeep):")
    print(out.head(10).round(1).to_string(index=False))
else:
    print("\n(Run the R scoring first to get", SAFETY, "then re-run this",
          "for the combined ranking.)")
    print("\nCleanest neighborhoods by 311 rate alone:")
    print(m.sort_values("requests_per_1000")
            .head(10)[["neighborhood", "requests_per_1000"]].round(1).to_string(index=False))
