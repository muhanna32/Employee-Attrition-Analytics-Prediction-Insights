USE HR_Analytics;
GO

-- Convenience view joining the star schema back into one analyst-friendly row
IF OBJECT_ID('dbo.vw_employee_full', 'V') IS NOT NULL DROP VIEW dbo.vw_employee_full;
GO
CREATE VIEW dbo.vw_employee_full AS
SELECT
    e.EmployeeNumber, e.Age, e.Gender, e.MaritalStatus, e.Education, e.EducationField, e.DistanceFromHome,
    j.JobRole, j.Department, j.JobLevel, j.BusinessTravel,
    f.MonthlyIncome, f.MonthlyRate, f.DailyRate, f.HourlyRate, f.OverTime, f.PercentSalaryHike,
    f.NumCompaniesWorked, f.StockOptionLevel, f.EnvironmentSatisfaction, f.JobInvolvement,
    f.JobSatisfaction, f.RelationshipSatisfaction, f.WorkLifeBalance, f.PerformanceRating,
    f.TotalWorkingYears, f.TrainingTimesLastYear, f.YearsAtCompany, f.YearsInCurrentRole,
    f.YearsSinceLastPromotion, f.YearsWithCurrManager, f.Attrition
FROM dbo.dim_employee e
JOIN dbo.fact_employment f ON f.EmployeeNumber = e.EmployeeNumber
JOIN dbo.dim_job j ON j.JobKey = f.JobKey;
GO

/* ----------------------------------------------------------------------------
   Q1. Overall attrition rate
   ---------------------------------------------------------------------------- */
SELECT
    COUNT(*) AS TotalEmployees,
    SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) AS Attritions,
    CAST(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS DECIMAL(5,4)) AS AttritionRate
FROM dbo.vw_employee_full;
GO

/* ----------------------------------------------------------------------------
   Q2. Attrition rate by department and job level
   ---------------------------------------------------------------------------- */
SELECT
    Department,
    JobLevel,
    COUNT(*) AS Headcount,
    CAST(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS DECIMAL(5,4)) AS AttritionRate
FROM dbo.vw_employee_full
GROUP BY Department, JobLevel
ORDER BY Department, JobLevel;
GO

/* ----------------------------------------------------------------------------
   Q3. Riskiest job roles — window function RANK() over attrition rate
   ---------------------------------------------------------------------------- */
WITH role_rates AS (
    SELECT
        JobRole,
        COUNT(*) AS Headcount,
        SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS AttritionRate
    FROM dbo.vw_employee_full
    GROUP BY JobRole
)
SELECT
    JobRole,
    Headcount,
    CAST(AttritionRate AS DECIMAL(5,4)) AS AttritionRate,
    RANK() OVER (ORDER BY AttritionRate DESC) AS RiskRank
FROM role_rates
ORDER BY RiskRank;
GO

/* ----------------------------------------------------------------------------
   Q4. Does OverTime meaningfully increase attrition risk?
   ---------------------------------------------------------------------------- */
SELECT
    OverTime,
    COUNT(*) AS Headcount,
    CAST(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS DECIMAL(5,4)) AS AttritionRate
FROM dbo.vw_employee_full
GROUP BY OverTime;
GO

/* ----------------------------------------------------------------------------
   Q5. Distance from home by job role, split by attrition
   ---------------------------------------------------------------------------- */
SELECT
    JobRole,
    Attrition,
    COUNT(*) AS Headcount,
    CAST(AVG(CAST(DistanceFromHome AS FLOAT)) AS DECIMAL(6,2)) AS AvgDistanceFromHome
FROM dbo.vw_employee_full
GROUP BY JobRole, Attrition
ORDER BY JobRole, Attrition;
GO

/* ----------------------------------------------------------------------------
   Q6. Average monthly income by education level, split by attrition
   ---------------------------------------------------------------------------- */
SELECT
    CASE Education
        WHEN 1 THEN 'Below College'
        WHEN 2 THEN 'College'
        WHEN 3 THEN 'Bachelor'
        WHEN 4 THEN 'Master'
        WHEN 5 THEN 'Doctor'
    END AS EducationLevel,
    Attrition,
    COUNT(*) AS Headcount,
    CAST(AVG(CAST(MonthlyIncome AS FLOAT)) AS DECIMAL(10,2)) AS AvgMonthlyIncome
FROM dbo.vw_employee_full
GROUP BY Education, Attrition
ORDER BY Education, Attrition;
GO

/* ----------------------------------------------------------------------------
   Q7. Tenure "danger window" — attrition rate by tenure bucket (CTE + CASE)
   ---------------------------------------------------------------------------- */
WITH tenure_buckets AS (
    SELECT
        Attrition,
        CASE
            WHEN YearsAtCompany <= 1 THEN '0-1'
            WHEN YearsAtCompany <= 3 THEN '1-3'
            WHEN YearsAtCompany <= 5 THEN '3-5'
            WHEN YearsAtCompany <= 10 THEN '5-10'
            ELSE '10+'
        END AS TenureBucket
    FROM dbo.vw_employee_full
)
SELECT
    TenureBucket,
    COUNT(*) AS Headcount,
    CAST(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS DECIMAL(5,4)) AS AttritionRate
FROM tenure_buckets
GROUP BY TenureBucket
ORDER BY
    CASE TenureBucket
        WHEN '0-1' THEN 1 WHEN '1-3' THEN 2 WHEN '3-5' THEN 3 WHEN '5-10' THEN 4 ELSE 5
    END;
GO

/* ----------------------------------------------------------------------------
   Q8. Do satisfaction scores separate leavers from stayers?
   ---------------------------------------------------------------------------- */
SELECT
    JobSatisfaction,
    EnvironmentSatisfaction,
    COUNT(*) AS Headcount,
    CAST(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS DECIMAL(5,4)) AS AttritionRate
FROM dbo.vw_employee_full
GROUP BY JobSatisfaction, EnvironmentSatisfaction
ORDER BY JobSatisfaction, EnvironmentSatisfaction;
GO

/* ----------------------------------------------------------------------------
   Q9. Does being passed over for promotion predict leaving?
   ---------------------------------------------------------------------------- */
WITH promotion_buckets AS (
    SELECT
        Attrition,
        CASE
            WHEN YearsSinceLastPromotion = 0 THEN '0 (just promoted)'
            WHEN YearsSinceLastPromotion <= 2 THEN '1-2'
            WHEN YearsSinceLastPromotion <= 5 THEN '3-5'
            ELSE '6+'
        END AS YearsSincePromotionBucket
    FROM dbo.vw_employee_full
)
SELECT
    YearsSincePromotionBucket,
    COUNT(*) AS Headcount,
    CAST(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS DECIMAL(5,4)) AS AttritionRate
FROM promotion_buckets
GROUP BY YearsSincePromotionBucket
ORDER BY
    CASE YearsSincePromotionBucket
        WHEN '0 (just promoted)' THEN 1 WHEN '1-2' THEN 2 WHEN '3-5' THEN 3 ELSE 4
    END;
GO

/* ----------------------------------------------------------------------------
   Q10. Income quartiles (NTILE) vs attrition rate
   ---------------------------------------------------------------------------- */
WITH income_quartiles AS (
    SELECT
        Attrition,
        MonthlyIncome,
        NTILE(4) OVER (ORDER BY MonthlyIncome) AS IncomeQuartile
    FROM dbo.vw_employee_full
)
SELECT
    IncomeQuartile,
    COUNT(*) AS Headcount,
    MIN(MonthlyIncome) AS MinIncome,
    MAX(MonthlyIncome) AS MaxIncome,
    CAST(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS DECIMAL(5,4)) AS AttritionRate
FROM income_quartiles
GROUP BY IncomeQuartile
ORDER BY IncomeQuartile;
GO

/* ----------------------------------------------------------------------------
   Q11. Younger / single / frequent-travel employees — combined risk profile
   ---------------------------------------------------------------------------- */
SELECT
    CASE WHEN Age < 35 THEN 'Under 35' ELSE '35+' END AS AgeGroup,
    MaritalStatus,
    BusinessTravel,
    COUNT(*) AS Headcount,
    CAST(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS DECIMAL(5,4)) AS AttritionRate
FROM dbo.vw_employee_full
GROUP BY CASE WHEN Age < 35 THEN 'Under 35' ELSE '35+' END, MaritalStatus, BusinessTravel
HAVING COUNT(*) >= 10   -- suppress tiny, noisy segments
ORDER BY AttritionRate DESC;
GO

/* ----------------------------------------------------------------------------
   Q12. Department x JobLevel attrition matrix (PIVOT)
   ---------------------------------------------------------------------------- */
WITH dept_level AS (
    SELECT Department, JobLevel,
           CAST(Attrition AS VARCHAR(3)) AS Attrition
    FROM dbo.vw_employee_full
),
counts AS (
    SELECT Department, JobLevel, Attrition, COUNT(*) AS Cnt
    FROM dept_level
    GROUP BY Department, JobLevel, Attrition
)
SELECT Department, [1], [2], [3], [4], [5]
FROM (
    SELECT Department, JobLevel,
           CAST(SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END) * 100.0 / SUM(1) AS DECIMAL(5,1)) AS AttritionRatePct
    FROM dept_level
    GROUP BY Department, JobLevel
) AS src
PIVOT (
    MAX(AttritionRatePct) FOR JobLevel IN ([1], [2], [3], [4], [5])
) AS pvt
ORDER BY Department;
GO
