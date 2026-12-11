"""CampaignWise AI - model comparison, final evaluation, lift, explanation, saving.

Run AFTER pp.py (needs train_processed.csv and test_processed.csv in this folder):
    python model_evaluation.py

Rules followed (no data leakage):
  - all tuning and model selection use cross-validation on the TRAIN set only
  - the TEST set is used once, for the final chosen model
"""
import joblib
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from sklearn.ensemble import GradientBoostingClassifier, RandomForestClassifier
from sklearn.inspection import permutation_importance
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (average_precision_score, confusion_matrix, f1_score,
                             precision_score, recall_score, roc_auc_score)
from sklearn.model_selection import GridSearchCV, StratifiedKFold, cross_validate
from sklearn.tree import DecisionTreeClassifier

SEED = 20
train = pd.read_csv("train_processed.csv")
test = pd.read_csv("test_processed.csv")
X_train, y_train = train.drop(columns="Response"), train["Response"]
X_test, y_test = test.drop(columns="Response"), test["Response"]
cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=SEED)
print(f"Train {X_train.shape}, Test {X_test.shape}, positive rate {y_train.mean():.1%}")

# ---------------------------------------------------------------- 1. tuning (CV on train)
candidates = {
    "Logistic Regression (baseline)": (
        LogisticRegression(class_weight="balanced", max_iter=2000),
        {"C": [0.001, 0.01, 0.1, 1, 10, 100]}),
    "Decision Tree": (
        DecisionTreeClassifier(class_weight="balanced", random_state=SEED),
        {"max_depth": [3, 5, 7], "min_samples_leaf": [5, 10, 20]}),
    "Random Forest": (
        RandomForestClassifier(class_weight="balanced", random_state=SEED),
        {"n_estimators": [100, 200], "max_depth": [3, 5, 7], "min_samples_leaf": [1, 2]}),
    "Gradient Boosting": (
        GradientBoostingClassifier(random_state=SEED),
        {"n_estimators": [50, 100, 150], "max_depth": [2, 3], "learning_rate": [0.05, 0.1]}),
}
best = {}
for name, (est, grid) in candidates.items():
    gs = GridSearchCV(est, grid, cv=cv, scoring="roc_auc", n_jobs=-1).fit(X_train, y_train)
    best[name] = gs.best_estimator_
    print(f"{name}: best params {gs.best_params_}  CV ROC-AUC {gs.best_score_:.3f}")

# ---------------------------------------------------------------- 2. comparison table (CV on train)
scoring = {"roc_auc": "roc_auc", "pr_auc": "average_precision",
           "precision": "precision", "recall": "recall", "f1": "f1"}
rows = []
for name, model in best.items():
    r = cross_validate(model, X_train, y_train, cv=cv, scoring=scoring)
    rows.append({"Model": name, **{k: f"{r['test_' + k].mean():.3f} +/- {r['test_' + k].std():.3f}"
                                    for k in scoring}})
table = pd.DataFrame(rows)
table.to_csv("model_comparison.csv", index=False)
print("\nCross-validation on TRAIN (5-fold):")
print(table.to_string(index=False))

# ---------------------------------------------------------------- 3. choose by CV ROC-AUC
cv_auc = {n: cross_validate(m, X_train, y_train, cv=cv, scoring="roc_auc")["test_score"].mean()
          for n, m in best.items()}
chosen_name = max(cv_auc, key=cv_auc.get)
model = best[chosen_name].fit(X_train, y_train)
print(f"\nChosen model (highest CV ROC-AUC): {chosen_name}")

# ---------------------------------------------------------------- 4. final test evaluation (ONCE)
proba = model.predict_proba(X_test)[:, 1]
pred = (proba >= 0.5).astype(int)
test_metrics = {
    "ROC-AUC": roc_auc_score(y_test, proba), "PR-AUC": average_precision_score(y_test, proba),
    "Precision": precision_score(y_test, pred, zero_division=0),
    "Recall": recall_score(y_test, pred), "F1": f1_score(y_test, pred),
}
pd.Series(test_metrics).round(3).to_csv("test_metrics.csv", header=["value"])
print("\nFinal TEST metrics (threshold 0.5):")
for k, v in test_metrics.items():
    print(f"  {k}: {v:.3f}")
print("Confusion matrix [[TN FP] [FN TP]]:\n", confusion_matrix(y_test, pred))

# ---------------------------------------------------------------- 5. lift / cumulative gains
order = np.argsort(-proba)
hits = y_test.values[order]
n, total = len(hits), hits.sum()
gains = []
for pct in range(10, 101, 10):
    k = int(round(n * pct / 100))
    captured = hits[:k].sum() / total
    gains.append({"Top % contacted": pct, "Responders captured %": round(100 * captured, 1),
                  "Lift": round(captured / (pct / 100), 2)})
gains = pd.DataFrame(gains)
gains.to_csv("lift_table.csv", index=False)
print("\nCumulative gains / lift on TEST:")
print(gains.to_string(index=False))
g30 = gains.loc[gains["Top % contacted"] == 30].iloc[0]
print(f"\nTarget check: ROC-AUC >= 0.80 -> {test_metrics['ROC-AUC']:.3f} "
      f"({'met' if test_metrics['ROC-AUC'] >= 0.80 else 'not met'});  "
      f"top 30% captures >= 60% -> {g30['Responders captured %']}% "
      f"({'met' if g30['Responders captured %'] >= 60 else 'not met'})")

x = [0] + gains["Top % contacted"].tolist()
y = [0] + gains["Responders captured %"].tolist()
plt.figure(figsize=(6, 5))
plt.plot(x, y, "-o", color="#1F5FBF", label="CampaignWise model")
plt.plot([0, 100], [0, 100], "--", color="gray", label="Random contact")
plt.axvline(30, color="#C0392B", ls=":", lw=1)
plt.xlabel("% of customers contacted")
plt.ylabel("% of responders captured")
plt.title("Cumulative gains (test set)")
plt.legend()
plt.tight_layout()
plt.savefig("lift_chart.png", dpi=150)
plt.close()

# ---------------------------------------------------------------- 6. explanation
# 6a. permutation importance (always works, evaluated on test)
imp = permutation_importance(model, X_test, y_test, scoring="roc_auc", n_repeats=10,
                             random_state=SEED, n_jobs=-1)
top = pd.Series(imp.importances_mean, index=X_test.columns).sort_values().tail(12)
plt.figure(figsize=(7, 5))
plt.barh(top.index, top.values, color="#1F5FBF")
plt.xlabel("Drop in ROC-AUC when the feature is shuffled")
plt.title("Most important features")
plt.tight_layout()
plt.savefig("feature_importance.png", dpi=150)
plt.close()

# 6b. SHAP (needs: pip install shap)
try:
    import shap
    explainer = shap.TreeExplainer(model) if hasattr(model, "feature_importances_") \
        else shap.LinearExplainer(model, X_train)
    sv = explainer.shap_values(X_test)
    if isinstance(sv, list):
        sv = sv[1]
    elif getattr(sv, "ndim", 2) == 3:
        sv = sv[:, :, 1]
    shap.summary_plot(sv, X_test, show=False)
    plt.tight_layout()
    plt.savefig("shap_summary.png", dpi=150)
    plt.close()
    print("Saved shap_summary.png")
except ImportError:
    print("SHAP not installed: run  pip install shap  and run this script again.")

# ---------------------------------------------------------------- 7. save the model
joblib.dump(model, "campaignwise_model.joblib")
print("Saved campaignwise_model.joblib (use it after campaignwise_preprocessor.joblib in the app)")
