"""Reusable preprocessing pipeline builder for the HR attrition dataset.

`build_preprocessor` is imported by both the preprocessing notebook (to
sanity-check the transform) and the modeling notebook (where it is fit
inside each cross-validation fold — never on the full dataset — to avoid
leakage).
"""

from sklearn.compose import ColumnTransformer
from sklearn.preprocessing import OneHotEncoder, StandardScaler

# Zero-variance columns dropped from the frame entirely.
ZERO_VARIANCE_COLS = ["EmployeeCount", "Over18", "StandardHours"]

# Row identifier — kept in the dataframe (needed to join risk_scores.csv back
# to employees later) but never referenced by build_preprocessor's transformer
# lists below, so ColumnTransformer's remainder="drop" excludes it from the
# model matrix automatically.
ID_COL = "EmployeeNumber"

# Nominal categorical columns one-hot encoded. OverTime/Gender/Attrition are
# handled separately as simple binary 0/1 maps (see notebook 02).
NOMINAL_CATEGORICAL = ["BusinessTravel", "Department", "EducationField", "JobRole", "MaritalStatus"]

# Ordinal columns kept as integers — already meaningfully ordered.
ORDINAL = [
    "Education", "EnvironmentSatisfaction", "JobInvolvement", "JobLevel", "JobSatisfaction",
    "PerformanceRating", "RelationshipSatisfaction", "StockOptionLevel", "WorkLifeBalance",
]

# Binary columns already mapped to 0/1 upstream — passed through unscaled.
BINARY_ENCODED = ["OverTime", "Gender"]

NUMERIC_CONTINUOUS = [
    "Age", "DailyRate", "DistanceFromHome", "HourlyRate", "MonthlyIncome", "MonthlyRate",
    "PercentSalaryHike", "TotalWorkingYears", "YearsAtCompany", "YearsInCurrentRole",
    "YearsSinceLastPromotion", "YearsWithCurrManager", "NumCompaniesWorked", "TrainingTimesLastYear",
]

ENGINEERED_NUMERIC = [
    "TenureRatio", "PromotionStagnation", "IncomePerLevel", "IncomeVsRoleMedian",
    "AvgTenurePerCompany", "YearsWithoutRoleChange", "SatisfactionIndex", "IsYoungAndOvertime",
]


def build_preprocessor(
    numeric_cols=None,
    nominal_categorical_cols=None,
    ordinal_cols=None,
    binary_cols=None,
) -> ColumnTransformer:
    """Build the ColumnTransformer used ahead of every model in Notebook 03.

    Numeric -> StandardScaler (needed for Logistic Regression/SVM/KNN,
    harmless for trees). Nominal categorical -> one-hot, drop first level.
    Ordinal and pre-encoded binary columns pass through unchanged.
    """
    numeric_cols = numeric_cols if numeric_cols is not None else NUMERIC_CONTINUOUS + ENGINEERED_NUMERIC
    nominal_categorical_cols = nominal_categorical_cols if nominal_categorical_cols is not None else NOMINAL_CATEGORICAL
    ordinal_cols = ordinal_cols if ordinal_cols is not None else ORDINAL
    binary_cols = binary_cols if binary_cols is not None else BINARY_ENCODED

    preprocessor = ColumnTransformer(
        transformers=[
            ("num", StandardScaler(), numeric_cols),
            ("cat", OneHotEncoder(drop="first", handle_unknown="ignore"), nominal_categorical_cols),
            ("ord", "passthrough", ordinal_cols),
            ("bin", "passthrough", binary_cols),
        ],
        remainder="drop",
    )
    return preprocessor
