/* ----------------------------------------------------------------------------
   SECTION 1 — Create database
   ---------------------------------------------------------------------------- */
IF DB_ID('HR_Analytics') IS NULL
BEGIN
    CREATE DATABASE HR_Analytics;
END
GO

USE HR_Analytics;
GO

/* ----------------------------------------------------------------------------
   SECTION 2 — Create tables: staging (flat, explicit types) + star schema
   ---------------------------------------------------------------------------- */
IF OBJECT_ID('dbo.staging_employee', 'U') IS NOT NULL DROP TABLE dbo.staging_employee;
GO
CREATE TABLE dbo.staging_employee (
    Age                         INT,
    Attrition                   VARCHAR(3),
    BusinessTravel              VARCHAR(30),
    DailyRate                   INT,
    Department                  VARCHAR(40),
    DistanceFromHome            INT,
    Education                   TINYINT,
    EducationField              VARCHAR(40),
    EmployeeCount               TINYINT,
    EmployeeNumber              INT,
    EnvironmentSatisfaction     TINYINT,
    Gender                      VARCHAR(10),
    HourlyRate                  INT,
    JobInvolvement              TINYINT,
    JobLevel                    TINYINT,
    JobRole                     VARCHAR(40),
    JobSatisfaction             TINYINT,
    MaritalStatus               VARCHAR(20),
    MonthlyIncome               INT,
    MonthlyRate                 INT,
    NumCompaniesWorked          TINYINT,
    Over18                      VARCHAR(1),
    OverTime                    VARCHAR(3),
    PercentSalaryHike           TINYINT,
    PerformanceRating           TINYINT,
    RelationshipSatisfaction    TINYINT,
    StandardHours               TINYINT,
    StockOptionLevel            TINYINT,
    TotalWorkingYears           TINYINT,
    TrainingTimesLastYear       TINYINT,
    WorkLifeBalance             TINYINT,
    YearsAtCompany              TINYINT,
    YearsInCurrentRole          TINYINT,
    YearsSinceLastPromotion     TINYINT,
    YearsWithCurrManager        TINYINT
);
GO

IF OBJECT_ID('dbo.dim_employee', 'U') IS NOT NULL DROP TABLE dbo.dim_employee;
GO
CREATE TABLE dbo.dim_employee (
    EmployeeNumber      INT PRIMARY KEY,
    Age                 INT,
    Gender              VARCHAR(10),
    MaritalStatus       VARCHAR(20),
    Education           TINYINT,
    EducationField      VARCHAR(40),
    DistanceFromHome    INT
);
GO

IF OBJECT_ID('dbo.dim_job', 'U') IS NOT NULL DROP TABLE dbo.dim_job;
GO
CREATE TABLE dbo.dim_job (
    JobKey          INT IDENTITY(1,1) PRIMARY KEY,
    JobRole         VARCHAR(40),
    Department      VARCHAR(40),
    JobLevel        TINYINT,
    BusinessTravel  VARCHAR(30),
    CONSTRAINT UQ_dim_job UNIQUE (JobRole, Department, JobLevel, BusinessTravel)
);
GO

IF OBJECT_ID('dbo.fact_employment', 'U') IS NOT NULL DROP TABLE dbo.fact_employment;
GO
CREATE TABLE dbo.fact_employment (
    EmployeeNumber              INT PRIMARY KEY REFERENCES dbo.dim_employee(EmployeeNumber),
    JobKey                      INT REFERENCES dbo.dim_job(JobKey),
    MonthlyIncome               INT,
    MonthlyRate                 INT,
    DailyRate                   INT,
    HourlyRate                  INT,
    OverTime                    VARCHAR(3),
    PercentSalaryHike           TINYINT,
    NumCompaniesWorked          TINYINT,
    StockOptionLevel            TINYINT,
    EnvironmentSatisfaction     TINYINT,
    JobInvolvement              TINYINT,
    JobSatisfaction             TINYINT,
    RelationshipSatisfaction    TINYINT,
    WorkLifeBalance             TINYINT,
    PerformanceRating           TINYINT,
    TotalWorkingYears           TINYINT,
    TrainingTimesLastYear       TINYINT,
    YearsAtCompany              TINYINT,
    YearsInCurrentRole          TINYINT,
    YearsSinceLastPromotion     TINYINT,
    YearsWithCurrManager        TINYINT,
    Attrition                   VARCHAR(3)
);
GO


BULK INSERT dbo.staging_employee
FROM 'C:\path\to\repo\data\raw\WA_Fn-UseC_-HR-Employee-Attrition.csv'  -- << update to your local checkout path
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);
GO

-- Populate star schema from staging
TRUNCATE TABLE dbo.fact_employment;
DELETE FROM dbo.dim_job;
DELETE FROM dbo.dim_employee;
GO

INSERT INTO dbo.dim_employee (EmployeeNumber, Age, Gender, MaritalStatus, Education, EducationField, DistanceFromHome)
SELECT EmployeeNumber, Age, Gender, MaritalStatus, Education, EducationField, DistanceFromHome
FROM dbo.staging_employee;
GO

INSERT INTO dbo.dim_job (JobRole, Department, JobLevel, BusinessTravel)
SELECT DISTINCT JobRole, Department, JobLevel, BusinessTravel
FROM dbo.staging_employee;
GO

INSERT INTO dbo.fact_employment (
    EmployeeNumber, JobKey, MonthlyIncome, MonthlyRate, DailyRate, HourlyRate, OverTime,
    PercentSalaryHike, NumCompaniesWorked, StockOptionLevel, EnvironmentSatisfaction,
    JobInvolvement, JobSatisfaction, RelationshipSatisfaction, WorkLifeBalance,
    PerformanceRating, TotalWorkingYears, TrainingTimesLastYear, YearsAtCompany,
    YearsInCurrentRole, YearsSinceLastPromotion, YearsWithCurrManager, Attrition
)
SELECT
    s.EmployeeNumber, j.JobKey, s.MonthlyIncome, s.MonthlyRate, s.DailyRate, s.HourlyRate, s.OverTime,
    s.PercentSalaryHike, s.NumCompaniesWorked, s.StockOptionLevel, s.EnvironmentSatisfaction,
    s.JobInvolvement, s.JobSatisfaction, s.RelationshipSatisfaction, s.WorkLifeBalance,
    s.PerformanceRating, s.TotalWorkingYears, s.TrainingTimesLastYear, s.YearsAtCompany,
    s.YearsInCurrentRole, s.YearsSinceLastPromotion, s.YearsWithCurrManager, s.Attrition
FROM dbo.staging_employee s
JOIN dbo.dim_job j
  ON j.JobRole = s.JobRole AND j.Department = s.Department
 AND j.JobLevel = s.JobLevel AND j.BusinessTravel = s.BusinessTravel;
GO

/* ----------------------------------------------------------------------------
   SECTION 4 — Data quality checks
   ---------------------------------------------------------------------------- */

-- Row count must equal 1470
SELECT COUNT(*) AS staging_row_count FROM dbo.staging_employee;

-- No NULLs anywhere in staging
SELECT
    SUM(CASE WHEN Age IS NULL THEN 1 ELSE 0 END) AS null_Age,
    SUM(CASE WHEN Attrition IS NULL THEN 1 ELSE 0 END) AS null_Attrition,
    SUM(CASE WHEN MonthlyIncome IS NULL THEN 1 ELSE 0 END) AS null_MonthlyIncome,
    SUM(CASE WHEN EmployeeNumber IS NULL THEN 1 ELSE 0 END) AS null_EmployeeNumber
FROM dbo.staging_employee;

-- No duplicate EmployeeNumber
SELECT EmployeeNumber, COUNT(*) AS cnt
FROM dbo.staging_employee
GROUP BY EmployeeNumber
HAVING COUNT(*) > 1;

-- Distinct-value checks proving the three constant columns carry zero information
SELECT
    (SELECT COUNT(DISTINCT EmployeeCount) FROM dbo.staging_employee)  AS distinct_EmployeeCount,
    (SELECT COUNT(DISTINCT Over18) FROM dbo.staging_employee)         AS distinct_Over18,
    (SELECT COUNT(DISTINCT StandardHours) FROM dbo.staging_employee)  AS distinct_StandardHours;

-- Row counts across the star schema should all reconcile to 1470
SELECT
    (SELECT COUNT(*) FROM dbo.dim_employee)    AS dim_employee_rows,
    (SELECT COUNT(*) FROM dbo.fact_employment) AS fact_employment_rows;
GO
