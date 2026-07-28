# Executive Summary

## Business Recommendations

### Situation
237 of 1,470 employees left in the observed period — a **16.1% attrition rate**. Using the plan's cost
assumption (75% of annualized monthly income per departure — a mid-point of the typical 50–200%-of-salary
replacement cost range), that's an estimated **$10.2M in replacement cost** ($43,084 per leaver on
average). HR currently finds out after the resignation letter arrives; the model built in Phase 5 exists
to surface this risk earlier.

### Top findings
1. **Overtime triples attrition risk and touches most departures.** Overtime employees leave at 30.5%
   vs 10.4% for everyone else — and despite being only 28% of the workforce, they account for **53.6%
   of all departures**.
2. **Attrition is concentrated in two roles.** Sales Representative (39.8% attrition) and Laboratory
   Technician (23.9%) together make up just 23% of headcount but **40.1% of all departures**.
3. **Most leavers go early.** Attrition is 34.9% in year one, falling to 8.1% at 10+ years — **51.5% of
   all leavers depart within their first 3 years.**
4. *(Supporting finding)* **Pay gap compounds the above.** The lowest income quartile has a 29.3%
   attrition rate vs 10.3% in the highest — a ~2.8x gap that overlaps heavily with the early-tenure,
   junior-level population driving findings 1–3.

### Recommendations
1. **Audit overtime load in Sales and Lab Technician teams.** These roles combine the highest overtime
   exposure with the highest attrition. Overtime is very likely a symptom of understaffing, not a
   direct cause — pilot additional headcount or workload rebalancing in these two teams before
   assuming a blanket overtime cap is the fix.
   **Target:** cut the overtime-flagged headcount in these two roles by 30% within two quarters, and
   track whether their attrition rate moves toward the company average (16.1%).
2. **Build a first-year retention track.** Structured onboarding, a 30/60/90-day check-in cadence, and
   a first-year mentor assignment, focused on the roles from Finding 2.
   **Target:** bring year-1 attrition from 34.9% down to under 25% within four quarters.
3. **Review compensation for the bottom income quartile**, prioritizing employees who also sit in the
   high-risk roles/early-tenure segment above.
   **Target:** close the gap between Q1 (29.3%) and Q2 (14.2%) attrition to under 5 points within two
   review cycles.
4. **Operationalize the risk model monthly.** Score all active employees with `models/best_model.pkl`,
   hand the HR business partner the top-50 list from `data/processed/risk_scores.csv`, and require a
   retention conversation — not an automated action — within 30 days for anyone in the "High" risk
   band.
   **Target:** 100% of High-risk-band employees receive a documented check-in within 30 days of being
   flagged, each quarter.

### How the model gets used
Monthly batch scoring → HR business partner reviews the top-50 at-risk list → a human-led retention
conversation, not an automated intervention and never a basis for termination decisions. `Gender` and
`Age` are excluded from the model inputs entirely (see Fairness, below) — scores are never split or
justified by these attributes.

### Limitations
- **Fictional, cross-sectional data.** No timestamp exists, so this is not a time-to-event model, and
  the specific numbers above (cost assumption, target percentages) are illustrative of the *method*,
  not validated against a real organization's finances.
- **Correlation, not causation.** Overtime being the top driver is an association — Recommendation 1
  is framed as a pilot/investigation for this reason, not a mandate.
- **Small positive class.** Only 237 leavers total — segment-level rates (e.g. role x tenure overlaps)
  are directional, not statistically bulletproof at small sample sizes.
- See the Model Card below for model-specific limitations (calibration, fairness gaps).

---

## Model Card

### What it does
Predicts the probability that an employee will leave (`Attrition = Yes`) from their HR record, using
a Logistic Regression classifier trained on 1,176 employees (80% of the IBM HR Analytics dataset) and
evaluated on a held-out 294-employee test set.

### Model
- **Algorithm:** Logistic Regression (L2 penalty, `C=0.1`, `class_weight='balanced'`)
- **Selection process:** 9 candidate models (Dummy, Logistic Regression L1/L2, Decision Tree, Random
  Forest, XGBoost, SVM-RBF, KNN, Naive Bayes) compared via 5-fold stratified cross-validation on
  ROC-AUC. Logistic Regression topped the roster (CV ROC-AUC ~0.843), ahead of SVM (~0.835) and the
  tree ensembles (Random Forest ~0.815, XGBoost ~0.807).
- **Class imbalance handling:** compared `class_weight='balanced'`, in-fold SMOTE, and no rebalancing.
  Class weighting won — it lifted mean CV recall from 0.458 to 0.711 for only a ~0.012 ROC-AUC cost,
  matching SMOTE's recall gain without synthetic data.
- **Decision threshold:** tuned to **0.30** (not the default 0.5) to favor recall, since a missed
  leaver costs far more (50-200% of annual salary to replace) than a false alarm (an HR conversation).

### Performance (held-out test set, n=294, 47 actual leavers)
| Metric | @ 0.5 threshold | @ 0.30 threshold (chosen) |
|---|---|---|
| ROC-AUC | 0.790 | 0.790 (threshold-independent) |
| PR-AUC | 0.561 | 0.561 (threshold-independent) |
| Recall (Yes) | 0.638 | 0.809 |
| Precision (Yes) | 0.34 | 0.257 |
| F1 (Yes) | 0.44 | 0.390 |

At the chosen threshold, the model correctly flags roughly 8 in 10 employees who actually leave, at the
cost of a higher false-alarm rate — an explicit, business-justified tradeoff, not a modeling accident.

### Top drivers (permutation importance + SHAP, in agreement)
1. `OverTime` — by far the strongest signal (~2x the next feature)
2. `IsYoungAndOvertime` (engineered interaction: Age<35 AND OverTime=Yes)
3. `YearsSinceLastPromotion`
4. `BusinessTravel`, `NumCompaniesWorked`, `MaritalStatus`, `StockOptionLevel`, `JobLevel`

### Limitations
- **Calibration is imperfect.** Predicted probabilities are overconfident in the mid-range (e.g. ~0.45
  predicted maps to only ~0.21 observed attrition) — the score should be used as a *relative risk
  ranking* (e.g. "top 50 at-risk employees"), not a literal probability.
- **Correlation, not causation.** `OverTime` being the top driver is an association; it may be a
  symptom of understaffing rather than a direct cause of attrition.
- **Fictional, cross-sectional data.** No timestamp exists, so this is not a time-to-event model, and
  results may not generalize to a real organization's dynamics.
- **Small positive class.** Only 237 leavers in the full dataset (47 in test) — CV estimates carry
  real variance.

### Fairness
Recall and false-positive rate were audited across `Gender` and `Age` (never used as model inputs):
- Recall: Male 87.1% vs Female 68.8% (18-point gap); Under-35 88.5% vs 35+ 71.4% (17-point gap)
- False-positive rate: Female 46.0% vs Male 43.5%; Under-35 57.4% vs 35+ 35.6%

These gaps are large enough to flag — the model currently catches meaningfully fewer at-risk women and
older employees. **`Gender` and `Age` are not used as model inputs** and any real deployment should
investigate this disparity (e.g. per-group threshold calibration) before acting on scores at scale.

### Artifacts
- `models/best_model.pkl` — full pipeline (preprocessing + classifier), joblib-serialized
- `data/processed/risk_scores.csv` — `EmployeeNumber`, predicted probability, risk band (Low/Medium/High)
  for all 1,470 employees, feeding the Power BI Risk Model page

---

## Data Dictionary

| Column | Type | Notes / decode map |
|---|---|---|
| Age | numeric | years |
| Attrition | target | Yes/No |
| BusinessTravel | categorical | Non-Travel / Travel_Rarely / Travel_Frequently |
| DailyRate | numeric | |
| Department | categorical | |
| DistanceFromHome | numeric | |
| Education | ordinal 1-5 | 1 Below College, 2 College, 3 Bachelor, 4 Master, 5 Doctor |
| EducationField | categorical | |
| EmployeeCount | dropped | zero variance (always 1) |
| EmployeeNumber | ID | row key — dropped from modeling, kept as key in SQL/CSV joins |
| EnvironmentSatisfaction | ordinal 1-4 | 1 Low ... 4 Very High |
| Gender | categorical | sensitive attribute — audit only, never a model input |
| HourlyRate | numeric | |
| JobInvolvement | ordinal 1-4 | 1 Low ... 4 Very High |
| JobLevel | ordinal 1-5 | |
| JobRole | categorical | |
| JobSatisfaction | ordinal 1-4 | 1 Low ... 4 Very High |
| MaritalStatus | categorical | sensitive attribute |
| MonthlyIncome | numeric | |
| MonthlyRate | numeric | |
| NumCompaniesWorked | numeric | |
| Over18 | dropped | zero variance (always 'Y') |
| OverTime | categorical (binary) | headline driver |
| PercentSalaryHike | numeric | |
| PerformanceRating | ordinal | only values 3-4 present — near-constant, weak predictor |
| RelationshipSatisfaction | ordinal 1-4 | |
| StandardHours | dropped | zero variance (always 80) |
| StockOptionLevel | ordinal 0-3 | |
| TotalWorkingYears | numeric | |
| TrainingTimesLastYear | numeric | |
| WorkLifeBalance | ordinal 1-4 | 1 Bad, 2 Good, 3 Better, 4 Best |
| YearsAtCompany | numeric | |
| YearsInCurrentRole | numeric | |
| YearsSinceLastPromotion | numeric | |
| YearsWithCurrManager | numeric | |

**Engineered features** (`src/features.py`): `TenureRatio`, `PromotionStagnation`, `IncomePerLevel`,
`IncomeVsRoleMedian` (median fit on train only — see Notebook 02), `AvgTenurePerCompany`,
`YearsWithoutRoleChange`, `SatisfactionIndex`, `AgeBand`/`TenureBand`/`DistanceBand`,
`IsYoungAndOvertime`.
