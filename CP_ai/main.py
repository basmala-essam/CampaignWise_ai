
from io import BytesIO

import pandas as pd
from fastapi import FastAPI, UploadFile, File, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import StreamingResponse

from backend import (
    read_upload,
    validate,
    predict,
    select_top,
    InputError,
    load_artifacts,
)

app = FastAPI(
    title="CampaignWise AI API",
    description="AI-powered marketing campaign response prediction API",
    version="1.0.0",
)

# Allow React development server to communicate with FastAPI
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:5173",
        "http://127.0.0.1:5173",
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/")
def home():
    return {
        "message": "Welcome to CampaignWise AI API",
        "status": "running",
    }


@app.get("/api/health")
def health_check():
    try:
        load_artifacts()
        return {
            "status": "healthy",
            "model": "loaded",
            "preprocessor": "loaded",
        }
    except Exception as error:
        raise HTTPException(
            status_code=503,
            detail=f"Model loading failed: {str(error)}",
        )


def process_csv(file: UploadFile):
    if not file.filename or not file.filename.lower().endswith(".csv"):
        raise HTTPException(
            status_code=400,
            detail="Please upload a CSV file.",
        )

    try:
        df = read_upload(file.file)
        df, warnings = validate(df)
        results = predict(df)

        return df, warnings, results

    except InputError as error:
        raise HTTPException(
            status_code=400,
            detail=str(error),
        )

    except Exception as error:
        raise HTTPException(
            status_code=500,
            detail=f"Prediction failed: {str(error)}",
        )


@app.post("/api/predict")
def predict_customers(
    file: UploadFile = File(...),
    top_percentage: float = Query(default=20, ge=1, le=100),
):
    df, warnings, results = process_csv(file)

    top_customers = select_top(results, top_percentage)

    return {
        "success": True,
        "total_customers": len(df),
        "predicted_customers": len(results),
        "selected_percentage": top_percentage,
        "selected_customers": len(top_customers),
        "warnings": warnings,
        "results": results.to_dict(orient="records"),
        "top_customers": top_customers.to_dict(orient="records"),
    }


@app.post("/api/predict/download")
def download_predictions(
    file: UploadFile = File(...),
):
    df, warnings, results = process_csv(file)

    output = BytesIO()
    results.to_csv(output, index=False)
    output.seek(0)

    return StreamingResponse(
        output,
        media_type="text/csv",
        headers={
            "Content-Disposition":
                'attachment; filename="campaignwise_predictions.csv"'
        },
    )
