
import joblib
import pandas as pd
from pathlib import Path

from features import CampaignFeatureEngineer, MARITAL_MAP

from sklearn.compose import ColumnTransformer
from sklearn.impute import SimpleImputer
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder, OrdinalEncoder, StandardScaler


BASE_DIR = Path(__file__).resolve().parent


# ==========================================
# 1. LOAD & STRUCTURAL CLEANING
# ==========================================

def load_and_clean_raw_data(filepath: str) -> pd.DataFrame:

    df = pd.read_csv(filepath, sep="\t")

    # Drop ID and constant columns
    df = df.drop(
        columns=["ID", "Z_CostContact", "Z_Revenue"],
        errors="ignore"
    )

    # Remove duplicate rows
    n_before = len(df)
    df = df.drop_duplicates().copy()

    print(f"Removed {n_before - len(df)} duplicate rows")

    # Remove invalid birth years
    df = df[df["Year_Birth"] >= 1940].copy()

    # Remove invalid income values
    df = df[
        (df["Income"].isna()) |
        (df["Income"] < 200_000)
    ].copy()

    # Standardize marital status
    df["Marital_Status"] = (
        df["Marital_Status"]
        .map(MARITAL_MAP)
        .fillna("Other")
    )

    return df


# ==========================================
# 2. BUILD PREPROCESSING PIPELINE
# ==========================================

def build_preprocessing_pipeline(X_train):

    ordinal_cols = ["Education"]

    education_categories = [
        ["Basic", "2n Cycle", "Graduation", "Master", "PhD"]
    ]

    nominal_cols = ["Marital_Status"]

    binary_cols = [
        "AcceptedCmp1",
        "AcceptedCmp2",
        "AcceptedCmp3",
        "AcceptedCmp4",
        "AcceptedCmp5",
        "Complain",
        "Has_Children",
        "Accepted_Any_Prior_Cmp",
    ]

    # Determine numeric columns after feature engineering
    sample_fe = CampaignFeatureEngineer().fit_transform(
        X_train.iloc[:5]
    )

    numeric_cols = [
        col for col in sample_fe.columns
        if col not in ordinal_cols + nominal_cols + binary_cols
    ]

    # Numerical preprocessing
    numeric_pipeline = Pipeline(
        steps=[
            ("imputer", SimpleImputer(strategy="median")),
            ("scaler", StandardScaler()),
        ]
    )

    # Categorical preprocessing
    preprocessor = ColumnTransformer(
        transformers=[
            (
                "num",
                numeric_pipeline,
                numeric_cols
            ),
            (
                "ord",
                OrdinalEncoder(
                    categories=education_categories,
                    handle_unknown="use_encoded_value",
                    unknown_value=-1
                ),
                ordinal_cols
            ),
            (
                "nom",
                OneHotEncoder(
                    drop="first",
                    sparse_output=False,
                    handle_unknown="ignore"
                ),
                nominal_cols
            ),
            (
                "bin",
                "passthrough",
                binary_cols
            ),
        ]
    )

    # Complete pipeline
    preprocessing_pipeline = Pipeline(
        steps=[
            (
                "feature_engineering",
                CampaignFeatureEngineer()
            ),
            (
                "preprocessor",
                preprocessor
            ),
        ]
    )

    return preprocessing_pipeline, numeric_cols, ordinal_cols, nominal_cols, binary_cols


# ==========================================
# 3. MAIN EXECUTION
# ==========================================

def main():

    print("Loading dataset...")

    dataset_path = BASE_DIR / "marketing_campaign.csv"

    df_clean = load_and_clean_raw_data(dataset_path)

    print("Dataset loaded:", df_clean.shape)

    # Separate features and target
    X = df_clean.drop(columns=["Response"])
    y = df_clean["Response"]

    # Stratified train/test split
    X_train, X_test, y_train, y_test = train_test_split(
        X,
        y,
        test_size=0.20,
        random_state=42,
        stratify=y
    )

    print("Train shape:", X_train.shape)
    print("Test shape:", X_test.shape)

    # Build pipeline
    (
        preprocessing_pipeline,
        numeric_cols,
        ordinal_cols,
        nominal_cols,
        binary_cols
    ) = build_preprocessing_pipeline(X_train)

    print("Fitting preprocessing pipeline...")

    # Fit only on training data
    X_train_processed = preprocessing_pipeline.fit_transform(
        X_train,
        y_train
    )

    # Transform test data
    X_test_processed = preprocessing_pipeline.transform(
        X_test
    )

    # Get encoded feature names
    ohe_feature_names = list(
        preprocessing_pipeline
        .named_steps["preprocessor"]
        .named_transformers_["nom"]
        .get_feature_names_out(nominal_cols)
    )

    final_feature_names = (
        numeric_cols
        + ordinal_cols
        + ohe_feature_names
        + binary_cols
    )

    # Convert to DataFrames
    X_train_ready = pd.DataFrame(
        X_train_processed,
        columns=final_feature_names,
        index=X_train.index
    )

    X_test_ready = pd.DataFrame(
        X_test_processed,
        columns=final_feature_names,
        index=X_test.index
    )

    # Save preprocessor
    preprocessor_path = BASE_DIR / "campaignwise_preprocessor.joblib"

    joblib.dump(
        preprocessing_pipeline,
        preprocessor_path
    )

    # Save processed datasets
    X_train_ready.assign(
        Response=y_train
    ).to_csv(
        BASE_DIR / "train_processed.csv",
        index=False
    )

    X_test_ready.assign(
        Response=y_test
    ).to_csv(
        BASE_DIR / "test_processed.csv",
        index=False
    )

    print("\nPreprocessing completed successfully!")

    print("Saved:")
    print("- campaignwise_preprocessor.joblib")
    print("- train_processed.csv")
    print("- test_processed.csv")

    print("\nFinal number of features:", len(final_feature_names))


if __name__ == "__main__":
    main()
