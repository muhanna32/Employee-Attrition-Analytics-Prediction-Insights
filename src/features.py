"""Engineered feature functions for the HR attrition dataset.

Row-wise features are stateless and safe to apply before or after a
train/test split. `IncomeVsRoleMedian` is stateful (it depends on a
group statistic) and is split into a `fit_` / `add_` pair so the median
is always computed on the training fold only, per the project's
split-before-fit rule.
"""

import numpy as np
import pandas as pd

AGE_BINS = [0, 25, 35, 45, 55, np.inf]
AGE_LABELS = ["<25", "25-34", "35-44", "45-54", "55+"]

TENURE_BINS = [-0.01, 1, 3, 5, 10, np.inf]
TENURE_LABELS = ["0-1", "1-3", "3-5", "5-10", "10+"]

DISTANCE_BINS = [-0.01, 5, 10, 20, np.inf]
DISTANCE_LABELS = ["0-5", "5-10", "10-20", "20+"]

SATISFACTION_COLS = [
    "JobSatisfaction", "EnvironmentSatisfaction", "WorkLifeBalance", "RelationshipSatisfaction",
]


def add_stateless_features(df: pd.DataFrame) -> pd.DataFrame:
    """Adds all row-wise engineered features. No fitting required."""
    df = df.copy()

    df["TenureRatio"] = df["YearsAtCompany"] / df["TotalWorkingYears"].replace(0, np.nan)
    df["TenureRatio"] = df["TenureRatio"].fillna(1.0)

    df["PromotionStagnation"] = df["YearsSinceLastPromotion"] / (df["YearsAtCompany"] + 1)

    df["IncomePerLevel"] = df["MonthlyIncome"] / df["JobLevel"]

    df["AvgTenurePerCompany"] = df["TotalWorkingYears"] / (df["NumCompaniesWorked"] + 1)

    df["YearsWithoutRoleChange"] = df["YearsInCurrentRole"]

    df["SatisfactionIndex"] = df[SATISFACTION_COLS].mean(axis=1)

    df["AgeBand"] = pd.cut(df["Age"], bins=AGE_BINS, labels=AGE_LABELS)
    df["TenureBand"] = pd.cut(df["YearsAtCompany"], bins=TENURE_BINS, labels=TENURE_LABELS)
    df["DistanceBand"] = pd.cut(df["DistanceFromHome"], bins=DISTANCE_BINS, labels=DISTANCE_LABELS)

    df["IsYoungAndOvertime"] = ((df["Age"] < 35) & (df["OverTime"] == 1)).astype(int)

    return df


def fit_role_income_medians(train_df: pd.DataFrame) -> pd.Series:
    """Fit JobRole -> median MonthlyIncome on the training fold only."""
    return train_df.groupby("JobRole")["MonthlyIncome"].median()


def add_income_vs_role_median(df: pd.DataFrame, role_medians: pd.Series) -> pd.DataFrame:
    """Apply a set of (train-fit) role medians to any frame — train or test."""
    df = df.copy()
    df["IncomeVsRoleMedian"] = df["MonthlyIncome"] - df["JobRole"].map(role_medians)
    return df
