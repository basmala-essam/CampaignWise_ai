"""CampaignWise AI - EDA & visualization.

Run from the project folder (next to marketing_campaign.csv and train_processed.csv):
    python eda.py
Figures are saved to ./eda/
Requires: pandas, numpy, matplotlib, seaborn
"""
import os

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
# Matplotlib implementations for the small subset of Seaborn plots used here.
# This avoids an optional Seaborn dependency while preserving the figure layout.
from types import SimpleNamespace


def _histplot(data, bins=None, ax=None, color=None, **kwargs):
    values = pd.Series(data).dropna()
    ax.hist(values, bins=bins, color=color)


def _boxplot(*args, data=None, x=None, y=None, ax=None, palette=None,
             hue=None, fliersize=None, color=None, **kwargs):
    if y is not None:
        groups = sorted(data[x].dropna().unique())
        values = [data.loc[data[x] == group, y].dropna() for group in groups]
        positions = list(range(1, len(groups) + 1))
        patch = ax.boxplot(values, positions=positions, patch_artist=True,
                           flierprops={"marker": "o", "markersize": fliersize or 3})
        for artist, pos in zip(patch["boxes"], positions):
            fill = palette[pos - 1] if palette and len(palette) >= pos else color
            artist.set_facecolor(fill)
        ax.set_xticks(positions, [str(group) for group in groups])
        ax.set_xlabel(str(x))
        ax.set_ylabel(str(y))
    else:
        values = pd.Series(x).dropna() if x is not None else pd.Series(args[0]).dropna()
        ax.boxplot(values, patch_artist=True, color=color,
                   flierprops={"marker": "o", "markersize": fliersize or 3})


sns = SimpleNamespace(histplot=_histplot, boxplot=_boxplot)

plt.style.use("seaborn-v0_8-whitegrid")
BLUE, GRAY = "#1F5FBF", "#9AA5B4"
os.makedirs("eda", exist_ok=True)


def save(name):
    plt.tight_layout()
    plt.savefig(f"eda/{name}.png", dpi=150)
    plt.close()


raw = pd.read_csv("marketing_campaign.csv", sep="\t")

# ---- cleaned copy (same rules as pp.py) -----------------------------------
clean = raw.drop(columns=["ID", "Z_CostContact", "Z_Revenue"])
clean = clean[clean["Year_Birth"] >= 1940]
clean = clean[clean["Income"].isna() | (clean["Income"] < 200_000)].copy()
marital_map = {"Married": "Partnered", "Together": "Partnered", "Single": "Single", "Alone": "Single",
               "Divorced": "Divorced", "Widow": "Widow", "Absurd": "Other", "YOLO": "Other"}
clean["Marital_Status"] = clean["Marital_Status"].map(marital_map).fillna("Other")
clean["Age"] = 2014 - clean["Year_Birth"]
spend = ["MntWines", "MntFruits", "MntMeatProducts", "MntFishProducts", "MntSweetProducts", "MntGoldProds"]
clean["Total_Spend"] = clean[spend].sum(axis=1)
clean["Total_Children"] = clean["Kidhome"] + clean["Teenhome"]
cmps = [f"AcceptedCmp{i}" for i in range(1, 6)]
clean["Prior_Campaigns_Accepted"] = clean[cmps].sum(axis=1)

# ---- 1. Data quality: target balance + missing values ----------------------
fig, ax = plt.subplots(1, 2, figsize=(11, 4))
rate = raw["Response"].value_counts().sort_index()
ax[0].bar(["No response (0)", "Response (1)"], rate.values, color=[GRAY, BLUE])
for i, v in enumerate(rate.values):
    ax[0].text(i, v, f"{v}\n({v / len(raw):.1%})", ha="center", va="bottom")
ax[0].set_title("Target balance (Response)")
ax[0].set_ylim(0, rate.max() * 1.18)
nulls = raw.isna().sum()
nulls = nulls[nulls > 0]
ax[1].bar(nulls.index, nulls.values, color=BLUE)
for i, v in enumerate(nulls.values):
    ax[1].text(i, v, f"{v} ({v / len(raw):.1%})", ha="center", va="bottom")
ax[1].set_title("Missing values per column (raw data)")
ax[1].set_ylim(0, max(nulls.values) * 1.3)
save("01_target_and_missing")

# ---- 2. Outliers before / after cleaning -----------------------------------
cols = ["Year_Birth", "Income", "MntWines", "MntMeatProducts", "NumWebPurchases", "NumWebVisitsMonth"]
for name, data, title in [("02_outliers_raw", raw, "Raw data"), ("03_outliers_cleaned", clean, "After cleaning")]:
    fig, axes = plt.subplots(2, 3, figsize=(12, 6))
    for a, c in zip(axes.ravel(), cols):
        sns.boxplot(x=data[c], ax=a, color=BLUE, fliersize=3)
        a.set_title(c)
        a.set_xlabel("")
    fig.suptitle(f"Boxplots: {title}")
    save(name)

# ---- 3. Distributions ------------------------------------------------------
fig, axes = plt.subplots(2, 2, figsize=(11, 7))
for a, c in zip(axes.ravel(), ["Age", "Income", "Total_Spend", "Recency"]):
    sns.histplot(clean[c].dropna(), bins=30, ax=a, color=BLUE)
    a.set_title(c)
    a.set_xlabel("")
save("04_distributions")

# ---- 4. Response rate by group ---------------------------------------------
fig, axes = plt.subplots(2, 2, figsize=(11, 7))
groups = [("Prior_Campaigns_Accepted", "Prior campaigns accepted"), ("Education", "Education"),
          ("Marital_Status", "Marital status"), ("Total_Children", "Number of children")]
for a, (c, t) in zip(axes.ravel(), groups):
    r = clean.groupby(c)["Response"].mean().mul(100)
    a.bar(r.index.astype(str), r.values, color=BLUE)
    a.axhline(clean["Response"].mean() * 100, color="#C0392B", ls="--", lw=1)
    a.set_title(f"Response rate (%) by {t}")
    a.tick_params(axis="x", rotation=30)
fig.text(0.5, 0.005, "Red dashed line = overall response rate", ha="center", fontsize=9)
save("05_response_rate_by_group")

# ---- 5. Behaviour: responders vs non-responders ----------------------------
fig, axes = plt.subplots(1, 4, figsize=(14, 4))
for a, c in zip(axes, ["Total_Spend", "Recency", "NumWebVisitsMonth", "Income"]):
    sns.boxplot(data=clean, x="Response", y=c, ax=a, palette=[GRAY, BLUE], hue="Response", legend=False, fliersize=2)
    a.set_title(c)
save("06_responders_vs_non")

# ---- 6. Which features relate to the target (processed train set) ----------
train = pd.read_csv("train_processed.csv")
corr = train.corr(numeric_only=True)["Response"].drop("Response").sort_values(key=abs, ascending=False).head(15)
fig, a = plt.subplots(figsize=(8, 6))
a.barh(corr.index[::-1], corr.values[::-1], color=[BLUE if v > 0 else GRAY for v in corr.values[::-1]])
a.set_title("Top 15 features by correlation with Response (train set)")
a.set_xlabel("Correlation (blue = positive, gray = negative)")
save("07_feature_correlation")

print("Saved figures to ./eda/")
