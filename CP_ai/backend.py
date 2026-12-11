"""CampaignWise AI - backend.

The app (Streamlit or anything else) only needs three calls:

    df = read_upload(uploaded_file)        # read + check the file, raises InputError
    df, warnings = validate(df)            # check columns and values, raises InputError
    results = predict(df)                  # ranked customers with probability and reasons

Needs in the same folder: features.py, campaignwise_preprocessor.joblib,
campaignwise_model.joblib  (created by pp.py and model_evaluation.py).

Quick test from the terminal:   python backend.py marketing_campaign.csv
"""
import io
import warnings as _warnings
from functools import lru_cache
from pathlib import Path
import joblib
import numpy as np
import pandas as pd

# Importing these makes the class available to joblib when it loads the preprocessor.
from features import MARITAL_MAP, CampaignFeatureEngineer  # noqa: F401

BASE_DIR = Path(__file__).resolve().parent

PREPROCESSOR_FILE = BASE_DIR / "campaignwise_preprocessor.joblib"
MODEL_FILE = BASE_DIR / "campaignwise_model.joblib"
MAX_ROWS = 50_000

# Columns the uploaded file must contain (same names as marketing_campaign.csv).
NUMERIC_COLUMNS = [
    "Year_Birth", "Income", "Kidhome", "Teenhome", "Recency",
    "MntWines", "MntFruits", "MntMeatProducts", "MntFishProducts", "MntSweetProducts", "MntGoldProds",
    "NumDealsPurchases", "NumWebPurchases", "NumCatalogPurchases", "NumStorePurchases", "NumWebVisitsMonth",
    "AcceptedCmp1", "AcceptedCmp2", "AcceptedCmp3", "AcceptedCmp4", "AcceptedCmp5", "Complain",
]
REQUIRED_COLUMNS = NUMERIC_COLUMNS + ["Education", "Marital_Status", "Dt_Customer"]
KNOWN_EDUCATION = ["Basic", "2n Cycle", "Graduation", "Master", "PhD"]
DATE_FORMAT = "%d-%m-%Y"

# Plain-language names shown to the user.
FRIENDLY = {
    "Total_Accepted_Cmps": "accepted earlier campaigns",
    "Accepted_Any_Prior_Cmp": "accepted at least one earlier campaign",
    "Recency": "days since last purchase",
    "Customer_Tenure_Days": "time as a customer",
    "NumCatalogPurchases": "catalog purchases",
    "NumWebPurchases": "web purchases",
    "NumStorePurchases": "store purchases",
    "NumWebVisitsMonth": "web visits per month",
    "NumDealsPurchases": "purchases with a discount",
    "Total_Spend": "total spending",
    "Avg_Spend_Per_Purchase": "average spend per purchase",
    "Meat_Spend_Ratio": "share of spending on meat",
    "Wine_Spend_Ratio": "share of spending on wine",
    "Gold_Spend_Ratio": "share of spending on gold products",
    "Deals_Purchase_Ratio": "share of purchases made with a discount",
    "Web_Purchase_Ratio": "share of purchases made online",
    "Total_Purchases": "total purchases",
    "Total_Children": "number of children",
    "Has_Children": "having children",
    "Family_Size": "family size",
    "Income": "income",
    "Age": "age",
    "Education": "education level",
    "Complain": "past complaints",
    "MntWines": "spending on wine",
    "MntFruits": "spending on fruit",
    "MntMeatProducts": "spending on meat",
    "MntFishProducts": "spending on fish",
    "MntSweetProducts": "spending on sweets",
    "MntGoldProds": "spending on gold products",
    "Kidhome": "young children at home",
    "Teenhome": "teenagers at home",
    "Marital_Status_Partnered": "being in a relationship",
    "Marital_Status_Single": "being single",
    "Marital_Status_Divorced": "being divorced",
    "Marital_Status_Widow": "being widowed",
    "Marital_Status_Other": "other marital status",
    "AcceptedCmp1": "accepted campaign 1",
    "AcceptedCmp2": "accepted campaign 2",
    "AcceptedCmp3": "accepted campaign 3",
    "AcceptedCmp4": "accepted campaign 4",
    "AcceptedCmp5": "accepted campaign 5",
}


class InputError(Exception):
    """A problem with the user's file. The message is written for the user."""


# ---------------------------------------------------------------- artifacts
@lru_cache(maxsize=1)
def load_artifacts():
    try:
        preprocessor = joblib.load(PREPROCESSOR_FILE)
        model = joblib.load(MODEL_FILE)
    except FileNotFoundError as e:
        raise RuntimeError(f"Model file not found: {e.filename}. Run pp.py and model_evaluation.py first.") from e
    names = [n.split("__", 1)[1] for n in
             preprocessor.named_steps["preprocessor"].get_feature_names_out()]
    return preprocessor, model, names


# ---------------------------------------------------------------- 1. read the upload
def read_upload(file) -> pd.DataFrame:
    """Accepts a path or a file-like object (e.g. Streamlit's uploader). Comma, semicolon or tab separated."""
    try:
        raw = file.read() if hasattr(file, "read") else open(file, "rb").read()
        if not raw or not raw.strip():
            raise InputError("The file is empty. Please upload a CSV file with one row per customer.")
        df = pd.read_csv(io.BytesIO(raw), sep=None, engine="python")
    except InputError:
        raise
    except (UnicodeDecodeError, pd.errors.ParserError, pd.errors.EmptyDataError, OSError):
        raise InputError("We could not read this file. Please upload a CSV text file (not Excel or PDF).")
    if df.empty:
        raise InputError("The file has column names but no customers (no rows).")
    if len(df) > MAX_ROWS:
        raise InputError(f"The file has {len(df):,} rows. The maximum is {MAX_ROWS:,}. Please upload a smaller file.")
    df.columns = [str(c).strip() for c in df.columns]
    return df


# ---------------------------------------------------------------- 2. validate
def validate(df: pd.DataFrame):
    """Returns (checked_df, warnings). Raises InputError with a clear message if the file cannot be used."""
    warnings = []
    missing = [c for c in REQUIRED_COLUMNS if c not in df.columns]
    if missing:
        raise InputError("These required columns are missing: " + ", ".join(missing)
                         + ". Please add them and upload the file again.")
    df = df.copy()

    # numbers
    for c in NUMERIC_COLUMNS:
        converted = pd.to_numeric(df[c], errors="coerce")
        bad = converted.isna() & df[c].notna()
        if bad.any():
            rows = ", ".join(str(i + 2) for i in df.index[bad][:5])
            raise InputError(f"Column '{c}' must contain numbers only. Check row(s): {rows}.")
        df[c] = converted
    nan_cols = [c for c in NUMERIC_COLUMNS if c != "Income" and df[c].isna().any()]
    if nan_cols:
        raise InputError("These columns have empty values: " + ", ".join(nan_cols) + ". Please fill them in.")
    neg = [c for c in NUMERIC_COLUMNS if c not in ("Year_Birth", "Income") and (df[c] < 0).any()]
    if neg:
        raise InputError("These columns cannot contain negative values: " + ", ".join(neg) + ".")
    if (df["Income"] < 0).any():
        raise InputError("Column 'Income' cannot contain negative values.")

    # dates
    dates = pd.to_datetime(df["Dt_Customer"], format=DATE_FORMAT, errors="coerce")
    if dates.isna().any():
        rows = ", ".join(str(i + 2) for i in df.index[dates.isna()][:5])
        raise InputError(f"Column 'Dt_Customer' must use the format DD-MM-YYYY (for example 04-09-2012). Check row(s): {rows}.")

    # warnings (the file is still usable)
    if df["Income"].isna().any():
        warnings.append(f"{int(df['Income'].isna().sum())} customer(s) have no income. A typical value was used.")
    odd_birth = (df["Year_Birth"] < 1920) | (df["Year_Birth"] > 2010)
    if odd_birth.any():
        warnings.append(f"{int(odd_birth.sum())} customer(s) have an unusual birth year. Please check them.")
    unknown_edu = ~df["Education"].isin(KNOWN_EDUCATION)
    if unknown_edu.any():
        warnings.append(f"{int(unknown_edu.sum())} customer(s) have an unknown education level.")
    unknown_marital = ~df["Marital_Status"].isin(MARITAL_MAP)
    if unknown_marital.any():
        warnings.append(f"{int(unknown_marital.sum())} customer(s) have an unknown marital status (treated as 'Other').")
    extra = [c for c in df.columns if c not in REQUIRED_COLUMNS and c not in ("ID", "Response")]
    if extra:
        warnings.append("These columns are not used and were ignored: " + ", ".join(extra[:8]) + ("..." if len(extra) > 8 else ""))
    return df, warnings


# ---------------------------------------------------------------- 3. predict
def _reasons(contrib_row, names, k=3):
    s = pd.Series(contrib_row, index=names)
    label = lambda n: FRIENDLY.get(n, n.replace("_", " ").lower())
    up = [label(n) for n, v in s.sort_values(ascending=False).head(k).items() if v > 0.05]
    down = [label(n) for n, v in s.sort_values().head(k).items() if v < -0.05]
    return ", ".join(up), ", ".join(down)


def predict(df: pd.DataFrame) -> pd.DataFrame:
    """df must already pass validate(). Returns customers ranked from most to least likely to respond."""
    preprocessor, model, names = load_artifacts()
    data = df[REQUIRED_COLUMNS].copy()
    data["Marital_Status"] = data["Marital_Status"].map(MARITAL_MAP).fillna("Other")
    with _warnings.catch_warnings():
        _warnings.simplefilter("ignore", UserWarning)  # scikit-learn feature-name notice, harmless here
        X = preprocessor.transform(data)
    X = pd.DataFrame(X, columns=names)
    proba = model.predict_proba(X)[:, 1]

    out = pd.DataFrame({
        "customer_id": df["ID"].values if "ID" in df.columns else np.arange(1, len(df) + 1),
        "probability": proba.round(4),
    })
    if hasattr(model, "coef_"):  # linear model: contribution = coefficient x standardized value
        contrib = X.values * model.coef_[0]
        pairs = [_reasons(row, names) for row in contrib]
        out["raises_probability"] = [p[0] for p in pairs]
        out["lowers_probability"] = [p[1] for p in pairs]
    out = out.sort_values("probability", ascending=False).reset_index(drop=True)
    out.insert(0, "rank", np.arange(1, len(out) + 1))
    return out


def select_top(results: pd.DataFrame, top_pct: float) -> pd.DataFrame:
    """The customers to contact: the top X percent of the ranked list."""
    return results.head(max(1, int(round(len(results) * top_pct / 100))))


if __name__ == "__main__":
    import sys
    path = sys.argv[1] if len(sys.argv) > 1 else "marketing_campaign.csv"
    try:
        frame, notes = validate(read_upload(path))
    except InputError as err:
        print("Input problem:", err)
        raise SystemExit(1)
    for n in notes:
        print("Note:", n)
    ranked = predict(frame)
    print(ranked.head(10).to_string(index=False))
