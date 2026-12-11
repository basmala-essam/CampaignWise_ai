"""Shared feature code for CampaignWise AI.

The transformer lives in its own module (not in pp.py) so that
campaignwise_preprocessor.joblib can be loaded from ANY script (backend, app).
"""
import numpy as np
import pandas as pd
from sklearn.base import BaseEstimator, TransformerMixin

MARITAL_MAP = {
    "Married": "Partnered",
    "Together": "Partnered",
    "Single": "Single",
    "Alone": "Single",
    "Divorced": "Divorced",
    "Widow": "Widow",
    "Absurd": "Other",
    "YOLO": "Other",
}


class CampaignFeatureEngineer(BaseEstimator, TransformerMixin):
    """Derives RFM, household, tenure, and prior campaign engagement features.

    Fits reference dates strictly on training data to prevent data leakage.
    """

    def __init__(self, reference_year: int = 2014):
        self.reference_year = reference_year
        self.max_dt_ = None

    def fit(self, X: pd.DataFrame, y=None):
        dt = pd.to_datetime(X["Dt_Customer"], format="%d-%m-%Y")
        self.max_dt_ = dt.max()
        return self

    def transform(self, X: pd.DataFrame) -> pd.DataFrame:
        X_out = X.copy()

        # 1. Temporal & Demographic Features
        dt = pd.to_datetime(X_out["Dt_Customer"], format="%d-%m-%Y")
        X_out["Customer_Tenure_Days"] = (self.max_dt_ - dt).dt.days
        X_out["Age"] = self.reference_year - X_out["Year_Birth"]

        # 2. Household Composition
        X_out["Total_Children"] = X_out["Kidhome"] + X_out["Teenhome"]
        X_out["Has_Children"] = (X_out["Total_Children"] > 0).astype(int)
        partner_count = np.where(X_out["Marital_Status"] == "Partnered", 2, 1)
        X_out["Family_Size"] = partner_count + X_out["Total_Children"]

        # 3. Monetary Features (RFM - Monetary)
        spend_cols = [
            "MntWines",
            "MntFruits",
            "MntMeatProducts",
            "MntFishProducts",
            "MntSweetProducts",
            "MntGoldProds",
        ]
        X_out["Total_Spend"] = X_out[spend_cols].sum(axis=1)
        # +1 smoothing prevents division by zero
        X_out["Wine_Spend_Ratio"] = X_out["MntWines"] / (
            X_out["Total_Spend"] + 1
        )
        X_out["Meat_Spend_Ratio"] = X_out["MntMeatProducts"] / (
            X_out["Total_Spend"] + 1
        )
        X_out["Gold_Spend_Ratio"] = X_out["MntGoldProds"] / (
            X_out["Total_Spend"] + 1
        )

        # 4. Purchase Frequency & Channel Ratios (RFM - Frequency)
        purch_cols = [
            "NumDealsPurchases",
            "NumWebPurchases",
            "NumCatalogPurchases",
            "NumStorePurchases",
        ]
        X_out["Total_Purchases"] = X_out[purch_cols].sum(axis=1)
        X_out["Avg_Spend_Per_Purchase"] = X_out["Total_Spend"] / (
            X_out["Total_Purchases"] + 1
        )
        X_out["Deals_Purchase_Ratio"] = X_out["NumDealsPurchases"] / (
            X_out["Total_Purchases"] + 1
        )
        X_out["Web_Purchase_Ratio"] = X_out["NumWebPurchases"] / (
            X_out["Total_Purchases"] + 1
        )

        # 5. Historical Campaign Responsiveness
        cmp_cols = [
            "AcceptedCmp1",
            "AcceptedCmp2",
            "AcceptedCmp3",
            "AcceptedCmp4",
            "AcceptedCmp5",
        ]
        X_out["Total_Accepted_Cmps"] = X_out[cmp_cols].sum(axis=1)
        X_out["Accepted_Any_Prior_Cmp"] = (
            X_out["Total_Accepted_Cmps"] > 0
        ).astype(int)

        # Drop raw date and birth year after feature extraction
        X_out = X_out.drop(columns=["Dt_Customer", "Year_Birth"])
        return X_out


