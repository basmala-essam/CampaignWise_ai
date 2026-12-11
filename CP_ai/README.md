# CampaignWise AI — Data Pipeline & Preprocessing

This module implements the data cleaning, leakage-free feature engineering, and preprocessing pipeline for **CampaignWise AI**[span_2](start_span)[span_2](end_span)[span_3](start_span)[span_3](end_span), corresponding to **Objective 1** (*"Prepare a clean, model-ready dataset with documented preprocessing steps"*)[span_4](start_span)[span_4](end_span).

## 1. Dataset Overview
- **Source File:** `marketing_campaign.csv` (tab-separated, `sep="\t"`, 2,240 raw rows × 29 columns)[span_5](start_span)[span_5](end_span).
- **Target Variable:** `Response` (binary campaign response: `1` = responded, `0` = did not respond; ~14.9% positive class rate, indicating class imbalance)[span_6](start_span)[span_6](end_span)[span_7](start_span)[span_7](end_span).

## 2. Cleaning & Preprocessing Decisions
1. **Dropped Non-Predictive & Constant Columns:** Removed `ID` (unique identifier) and zero-variance columns `Z_CostContact` (constant `3`) and `Z_Revenue` (constant `11`).
2. **Removed Corrupt / Erroneous Records (4 rows removed):**
   - Filtered out impossible birth years (`Year_Birth < 1940`, specifically `1893`, `1899`, and `1900`).
   - Filtered out an extreme income entry error (`Income = 666,666` paired with minimal product spend).
   - Resulting cleaned dataset before splitting: **2,236 rows**.
3. **Standardized `Marital_Status` Categories:** Consolidated noisy/rare labels into cleaner groups (`Married`, `Together` $\rightarrow$ `Partnered`; `Single`, `Alone` $\rightarrow$ `Single`; `Absurd`, `YOLO` $\rightarrow$ `Other`, while keeping `Divorced` and `Widow`).
4. **Stratified Train / Test Split (80/20):** Split data into `X_train` (1,788 rows) and `X_test` (448 rows) using `stratify=y` **before** imputation, scaling, or encoding to prevent data leakage.
5. **Leakage-Free Feature Engineering (`CampaignFeatureEngineer`):**
   - **Temporal & Demographic:** `Customer_Tenure_Days` (computed relative to the training set's maximum `Dt_Customer` date) and `Age` (derived from `Year_Birth`).
   - **Household:** `Total_Children`, `Has_Children`, and `Family_Size`.
   - **Monetary (RFM):** `Total_Spend`, `Wine_Spend_Ratio`, `Meat_Spend_Ratio`, and `Gold_Spend_Ratio`.
   - **Frequency & Channel Ratios (RFM):** `Total_Purchases`, `Avg_Spend_Per_Purchase`, `Deals_Purchase_Ratio`, and `Web_Purchase_Ratio`.
   - **Prior Campaign Engagement:** `Total_Accepted_Cmps` and `Accepted_Any_Prior_Cmp`.
6. **Encoding, Missing Value Imputation & Scaling (`ColumnTransformer`):**
   - **Numeric features:** Median imputation (`SimpleImputer(strategy="median")`) for the 24 missing `Income` values, followed by `StandardScaler` fitted strictly on `X_train`.
   - **Ordinal feature (`Education`):** Encoded in order (`Basic` < `2n Cycle` < `Graduation` < `Master` < `PhD`).
   - **Nominal feature (`Marital_Status`):** One-hot encoded (`OneHotEncoder(drop="first", handle_unknown="ignore")`).
   - **Binary features:** Passed through without scaling.
   - Final processed feature count: **41 features**.

> **Note on Class Imbalance:** Handling class imbalance (e.g., SMOTE or class weights)[span_8](start_span)[span_8](end_span) should be applied strictly inside the model training / cross-validation stage on the training split—never before splitting.

## 3. Project Artifacts
- `pp.py`: End-to-end data cleaning, feature engineering, and preprocessing script.
- `campaignwise_preprocessor.joblib`: Fitted `scikit-learn` pipeline for downstream modeling, SHAP explanations, and Streamlit CSV inference[span_9](start_span)[span_9](end_span)[span_10](start_span)[span_10](end_span)[span_11](start_span)[span_11](end_span).
- `train_processed.csv`: Processed training set (`1,788` rows) + `Response`.
- `test_processed.csv`: Processed hold-out test set (`448` rows) + `Response`[span_12](start_span)[span_12](end_span).
- `requirements.txt`: Python dependencies for the project environment[span_13](start_span)[span_13](end_span).

## 4. How to Run
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python pp.py