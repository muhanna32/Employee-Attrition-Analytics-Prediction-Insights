# Employee Attrition Analytics: Prediction & Insights

![Dashboard](powerbi/screenshots/01_overview.png)

## Problem
A company of 1,470 employees loses 237 of them (16.1%) in the observed period, at an estimated $10.2M
replacement cost. HR currently reacts *after* a resignation letter arrives. This project identifies
which employees are at high risk of leaving, what drives that risk, and where HR should spend a
limited retention budget — end to end, from raw CSV to a SQL Server warehouse to a trained classifier
to an interactive Power BI dashboard.

## Key Results
- Overtime is the strongest attrition driver by a wide margin: 30.5% attrition rate vs 10.4% for
  everyone else, and overtime employees account for 53.6% of all departures despite being 28% of
  headcount.
- Attrition is concentrated: Sales Representative + Laboratory Technician make up 23% of headcount
  but 40.1% of all departures; 51.5% of leavers depart within their first 3 years.
- Built a Logistic Regression classifier — ROC-AUC 0.790, recall 0.809 at a business-tuned 0.30
  threshold — beating 8 other model types compared via 5-fold cross-validation.
- Delivered a 3-page Power BI dashboard with employee-level risk scoring (`powerbi/HR_Attrition_Dashboard.pbix`).

## Status
All phases complete:
- [x] Repo scaffold + environment
- [x] EDA (`notebooks/01_eda.ipynb`) — profiling + 8 analytical questions + statistical tests
- [x] SQL Server layer (`sql/schema_and_load.sql`, `sql/analysis_queries.sql`)
- [x] Feature engineering & preprocessing pipeline (`notebooks/02_preprocessing_features.ipynb`, `src/`)
- [x] Model development & evaluation (`notebooks/03_modeling_evaluation.ipynb`, `models/best_model.pkl`)
- [x] Power BI dashboard (`powerbi/HR_Attrition_Dashboard.pbix`)
- [x] Executive summary & business recommendations (`reports/executive_summary.md`)

## Tech Stack
Python (Pandas, NumPy, Scikit-Learn, XGBoost, imbalanced-learn, SHAP, Matplotlib, Seaborn, SciPy) ·
SQL Server · Power Query · DAX · Power BI

## Project Structure
```
.
├── data/
│   ├── raw/            raw CSV
│   └── processed/      hr_clean.csv, train.csv, test.csv, risk_scores.csv
├── notebooks/
│   ├── 01_eda.ipynb                     data understanding + exploratory analysis
│   ├── 02_preprocessing_features.ipynb  cleaning, feature engineering, leakage-safe split
│   └── 03_modeling_evaluation.ipynb     baselines, CV model comparison, tuning, SHAP, fairness
├── src/
│   ├── features.py       engineered feature functions
│   └── preprocessing.py  build_preprocessor() ColumnTransformer, reused in Notebook 03
├── sql/
│   ├── schema_and_load.sql    DB, staging table, star schema, load, QA checks
│   └── analysis_queries.sql   12 business questions (window functions, CTEs, NTILE, PIVOT)
├── models/
│   └── best_model.pkl   full pipeline (preprocessing + Logistic Regression), joblib
├── powerbi/
│   ├── HR_Attrition_Dashboard.pbix
│   ├── theme.json        custom Power BI theme, matches the Python chart palette
│   └── screenshots/       01_overview.png, 02_drivers.png, 03_risk_model.png
└── reports/
    ├── figures/                 exported figures (EDA + modeling)
    └── executive_summary.md     business recommendations + Model Card + data dictionary
```

## Data
IBM HR Analytics dataset — 1,470 employees, 35 features, 16.1% attrition. 0 nulls, 0 duplicates — no
cleaning story here; the value is in feature engineering, modeling, and business framing instead.

## Approach
1. Data understanding & quality assessment (`notebooks/01_eda.ipynb`)
2. SQL Server warehouse: star schema + 12 analytical queries (`sql/`)
3. Feature engineering & leakage-safe preprocessing pipeline (`notebooks/02_preprocessing_features.ipynb`, `src/`)
4. Model development, tuning & evaluation (`notebooks/03_modeling_evaluation.ipynb`)
5. Power BI dashboard & business recommendations (`powerbi/`, `reports/executive_summary.md`)

## Key Visualizations
| | |
|---|---|
| ![Overtime](reports/figures/05_attrition_by_overtime.png) | ![Job Role](reports/figures/04_attrition_by_jobrole.png) |
| Overtime employees leave at ~3x the rate of others — the headline driver. | Attrition is role-concentrated: Sales Representative far above average. |
| ![Tenure](reports/figures/10_attrition_by_tenure_bucket.png) | ![SHAP](reports/figures/22_shap_summary.png) |
| Risk peaks in year one and declines with tenure — an early-tenure "danger window." | SHAP confirms OverTime dominates model predictions, in agreement with permutation importance. |

## Model Performance
| Model | ROC-AUC | Recall (@0.30 threshold) | Precision | F1 |
|---|---|---|---|---|
| Logistic Regression (L2, class_weight=balanced) | 0.790 | 0.809 | 0.257 | 0.390 |

Full model comparison (9 candidates via 5-fold CV), tuning process, and explainability (SHAP,
permutation importance, fairness audit) in `notebooks/03_modeling_evaluation.ipynb`.

## Findings & Recommendations
Full detail with targets in `reports/executive_summary.md`. Summary:
- **Audit overtime load** in Sales/Lab Technician teams — likely an understaffing symptom, not a
  standalone cause. Target: cut overtime-flagged headcount in these roles by 30% in two quarters.
- **Build a first-year retention track** (structured onboarding, 30/60/90-day check-ins, mentorship).
  Target: bring year-1 attrition from 34.9% to under 25% in four quarters.
- **Review pay for the bottom income quartile** (29.3% attrition vs 10.3% in the top quartile).
- **Operationalize the model monthly**: HR reviews the top-50 at-risk list from
  `data/processed/risk_scores.csv` and holds a retention conversation — never an automated action, and
  never using `Gender`/`Age` (audited for fairness, excluded from the model).

## Limitations
- Fictional, cross-sectional data — no timestamp, so this is not a time-to-event model.
- Correlation, not causation — especially for `OverTime`, the top driver.
- Small positive class (237 leavers) — CV and fairness estimates carry real variance.
- Model calibration is imperfect in the mid-range; scores are a relative risk ranking, not a literal
  probability. Full caveats in the Model Card (`reports/executive_summary.md`).

## How to Run
```bash
pip install -r requirements.txt
jupyter notebook notebooks/01_eda.ipynb
```
SQL layer: `sqlcmd -S localhost\SQLEXPRESS -E -C -i sql/schema_and_load.sql` (update the CSV path in
the script first), then `sql/analysis_queries.sql`. Power BI: open `powerbi/HR_Attrition_Dashboard.pbix`.

## Contact
muhana084@gmail.com
