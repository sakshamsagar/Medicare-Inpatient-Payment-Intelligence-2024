# Medicare Inpatient Payment Intelligence — 2024

## Problem Statement

How much do U.S. hospitals charge versus what they actually receive? Who absorbs the difference—the government, the patient, or the hospital?

This project answers these questions by analyzing **145,879 inpatient records** across **2,906 hospitals** using real CMS Medicare data. Using PostgreSQL, additional financial metrics were engineered to uncover pricing inefficiencies, reimbursement disparities, patient burden, and geographic inequities. The results were then visualized through an interactive Power BI dashboard consisting of Executive, Geographic, and Clinical analysis pages.

---

## Data Source

| Attribute      | Details                                                    |
| -------------- | ---------------------------------------------------------- |
| **Source**     | Centers for Medicare & Medicaid Services (CMS)             |
| **Dataset**    | Medicare Inpatient Hospitals – by Provider and Service     |
| **Data Year**  | 2024                                                       |
| **Coverage**   | 2,906 Hospitals · 51 States · 540 DRG Codes                |
| **Records**    | 145,879 Rows × 15 Columns                                  |
| **Population** | Medicare Fee-For-Service (FFS) Part A Inpatient Discharges |

**Dataset URL:**
https://data.cms.gov/provider-summary-by-type-of-service/medicare-inpatient-hospitals

### Important Notes

* Covers Medicare Fee-For-Service (FFS) inpatient claims only.
* Excludes Medicare Advantage, private insurance, Medicaid-only, and uninsured patients.
* Records with 10 or fewer discharges are excluded by CMS for privacy protection.
* Maryland hospitals operate under a unique All-Payer Rate Setting Model and are excluded from national payment benchmarks in this analysis.

---

## Tools & Technologies

* **PostgreSQL**
* **Power BI Desktop**
* **DAX**
* **SQL**
* **Star Schema Data Modeling**
* **Healthcare Analytics**

---

## Project Architecture

```text
CMS Medicare Data (CSV)
        │
        ▼
PostgreSQL Raw Table
(medicare_inpatient_raw)
        │
        ▼
Data Profiling
(12 Diagnostic Queries)
        │
        ▼
Cleaned View
(medicare_inpatient_cleaned)
        │
        ▼
Star Schema Design
├── dim_hospital
├── dim_drg
└── fact_medicare_payments
        │
        ▼
Power BI Data Model
(Relationships + DAX Measures)
        │
        ▼
Interactive Dashboard
├── Executive Summary
├── Geographic Analysis
└── DRG Clinical Analysis
```

---

## SQL Methodology

### Phase 1 — Data Profiling

Before any transformation or cleaning was performed, a series of diagnostic queries were executed to understand the structure, completeness, and quality of the dataset.

Key profiling activities included:

* Validating total row counts
* Auditing null values across all columns
* Identifying unique hospitals, states, and DRG codes
* Analyzing financial distributions
* Detecting low-volume records
* Evaluating Maryland's special payment model
* Identifying top diagnosis groups by discharge volume
* Checking for payment anomalies
* Verifying ZIP code quality
* Auditing city name formatting
* Correcting RUCA-based geographic classifications
* Validating all engineered financial metrics

### Key Profiling Findings

| Finding                  | Result  |
| ------------------------ | ------- |
| Total Records            | 145,879 |
| Unique Hospitals         | 2,906   |
| Unique States            | 51      |
| Unique DRGs              | 540     |
| Null Values              | 0       |
| Average Charge Billed    | $96K    |
| Average Total Payment    | $19K    |
| Average Medicare Payment | $15K    |
| Maryland Records         | 3,531   |
| Low-Volume Records       | 73,616  |
| Financial Anomalies      | 0       |

### Phase 2 — Data Cleaning

To preserve data integrity, all cleaning operations were performed within a PostgreSQL view rather than modifying the raw source table.

#### Cleaning Decisions

| Issue Identified                                 | Resolution                                     |
| ------------------------------------------------ | ---------------------------------------------- |
| Maryland payment model differs from rest of U.S. | Flagged for exclusion from national benchmarks |
| Low-volume discharge records                     | Assigned reliability tiers                     |
| RUCA decimal classification issues               | Corrected using decimal thresholds             |
| Missing business metrics                         | Engineered new financial measures              |

### Engineered Financial Metrics

Six additional financial metrics were derived:

* Average Non-Medicare Payment
* Average Uncollected Revenue
* Markup Ratio
* Medicare Coverage Percentage
* Total Medicare Spend
* Total Patient Burden

These metrics serve as the foundation for all dashboard KPIs and insights.
## Star Schema Design

A dimensional star schema was implemented in PostgreSQL to optimize Power BI performance, simplify relationship management, and support scalable analytics.

```text
                 dim_hospital
                 (2,906 rows)
                      │
                      │
     dim_drg ─────────┼──────── fact_medicare_payments
     (540 rows)       │            (145,879 rows)
```

### Dimension Tables

#### dim_hospital

Contains descriptive information about hospitals.

* Hospital Unique ID (Primary Key)
* Hospital Name
* City
* State
* ZIP Code
* Area Classification
* State Full Name

#### dim_drg

Contains Diagnosis Related Group (DRG) information.

* Diagnosis Code (Primary Key)
* Diagnosis Description
* DRG Short Description

### Fact Table

#### fact_medicare_payments

Stores financial and operational measures for each Hospital–DRG combination.

Key fields include:

* Total Patients Discharged
* Average Amount Billed
* Average Total Payment
* Average Medicare Payment
* Average Non-Medicare Payment
* Average Uncollected Revenue
* Markup Ratio
* Medicare Coverage Percentage
* Total Medicare Spend
* Total Patient Burden
* Volume Reliability
* Payment Model Flag

### Design Decisions

* Raw source table preserved as the system of record.
* All transformations performed through a view layer.
* Referential integrity enforced using foreign keys.
* Full state names added for improved dashboard readability.
* Short DRG descriptions created for cleaner chart labels.
* One fact row represents a unique Hospital–DRG combination.

---

## DAX Measures

Custom DAX measures were created to transform raw financial records into business-focused KPIs.

### Core Financial Measures

| Measure                   | Result    |
| ------------------------- | --------- |
| Total Medicare Spend      | $72.27bn  |
| Total Patient Burden      | $15.56bn  |
| Total Charge Billed       | $454.21bn |
| Total Uncollected Revenue | $366.38bn |
| Total Discharges          | 5M        |
| Avg Charge Billed         | $98.06K   |
| Avg Medicare Payment      | $15.60K   |
| Avg Patient Burden        | $3.40K    |
| Avg Payment Gap           | $79.06K   |
| Avg Markup Ratio          | 5.27x     |
| Avg Medicare Coverage %   | 80.86%    |

### Dynamic Insight Measures

| Measure                      | Result        |
| ----------------------------- | ------------- |
| Best Medicare Coverage State | Wyoming       |
| Highest Markup State         | Nevada        |
| Most Expensive DRG           | CAR-T Therapy |
| Most Frequent DRG            | Septicemia    |
| Rural vs Urban Coverage Gap  | 3.89%         |

---

## Dashboard Pages & Insights

The dashboard consists of three interconnected analytical pages designed to answer financial, geographic, and clinical questions.

---

### Page 1 — Executive Summary

Provides a national overview of Medicare inpatient spending, hospital pricing behavior, and reimbursement patterns.

#### KPI Cards

* Total Medicare Spend
* Total Discharges
* Avg Markup Ratio
* Avg Medicare Coverage %
* Avg Charge Billed
* Avg Medicare Payment
* Avg Patient Burden
* Avg Uncollected Revenue

#### Visualizations

* Bill Composition Analysis
* State-Level Medicare Spend Treemap
* Top 10 States by Markup Ratio
* Area Classification Comparison
* Charge vs Payment Scatter Plot
* Global Interactive Filters

#### Key Insights

* Hospitals billed **$454.21bn**, yet only a fraction was ultimately paid.
* Nevada records the highest markup ratio nationally.
* California leads total Medicare spending.
* Average patient burden remains relatively small compared with overall billed charges.

> Insert Executive Summary Screenshot Here

---

### Page 2 — Geographic Analysis

Explores geographic disparities in reimbursement patterns, patient burden, and Medicare coverage.

#### KPI Cards

* Rural vs Urban Coverage Gap
* Best Medicare Coverage State
* Highest Markup State
* Total Charge Billed

#### Visualizations

* State Ranking Matrix
* Medicare Spend Map
* Top States by Medicare Coverage %
* Top States by Payment Gap
* Area Classification Analysis
* Top States by Patient Burden

#### Key Insights

* Wyoming demonstrates the highest Medicare coverage percentage.
* Rural hospitals exhibit stronger Medicare coverage than urban hospitals.
* District of Columbia records the highest patient burden.
* California shows the largest average payment gap.

> Insert Geographic Analysis Screenshot Here

---

### Page 3 — DRG Clinical Analysis

Provides diagnosis-level insights into inpatient costs, discharge volume, markup behavior, and payment efficiency.

#### KPI Cards

* Total DRGs
* Most Expensive DRG
* Most Frequent DRG
* Max DRG Charge

#### Visualizations

* DRG Performance Matrix
* Top DRGs by Average Charge
* Top DRGs by Discharge Volume
* Top DRGs by Markup Ratio

#### Key Insights

* Septicemia is the most common Medicare inpatient diagnosis.
* CAR-T Therapy is the most expensive DRG nationally.
* Minor procedures often exhibit higher markup ratios than complex treatments.
* Heart Failure remains one of the most common inpatient conditions.

> Insert DRG Analysis Screenshot Here

---

## Key Findings

### 1. Hospitals Billed Over $454 Billion

Hospitals submitted over **$454 billion** in inpatient charges, while a large portion of those charges were never collected due to reimbursement structures and contractual adjustments.

### 2. Hospitals Charge 5.27x What They Receive

The average hospital billed more than five times the amount ultimately reimbursed, highlighting significant differences between listed charges and actual payments.

### 3. Medicare Funds Most Hospital Payments

Medicare contributes more than **80%** of total payments received, making it the dominant payer within the dataset.

### 4. Rural Patients Are Better Protected Financially

Rural hospitals demonstrate higher Medicare coverage percentages, reducing average out-of-pocket burden relative to urban regions.

### 5. Wyoming Leads Medicare Coverage

Wyoming records the strongest Medicare coverage percentage among all states analyzed.

### 6. Nevada Has The Highest Markup Ratios

Hospitals in Nevada display the most aggressive pricing behavior relative to actual reimbursement levels.

### 7. Septicemia Is The Most Common Diagnosis

Septicemia accounts for the highest inpatient discharge volume nationwide.

### 8. CAR-T Therapy Is The Most Expensive DRG

CAR-T cancer therapy records the highest average billed charge per inpatient stay.

### 9. Minor Procedures Often Show Larger Markups

Certain lower-complexity procedures exhibit significantly higher markup ratios than major surgical treatments.

### 10. Patient Burden Varies Significantly By Geography

Out-of-pocket responsibility differs substantially across states, revealing geographic disparities in healthcare costs.
## Data Limitations

Understanding the limitations of the dataset is critical when interpreting the results of this analysis.

### 1. Medicare Fee-For-Service Only

This dataset includes only Medicare Fee-For-Service (FFS) Part A inpatient claims. It excludes:

* Medicare Advantage plans
* Private insurance
* Medicaid-only patients
* Uninsured patients

As a result, findings should not be interpreted as representative of the entire U.S. healthcare system.

### 2. CMS Privacy Threshold

CMS suppresses records with 10 or fewer discharges to protect patient privacy.

More than half of the remaining records contain only 11–20 discharges and should be interpreted with caution when making comparisons.

### 3. Maryland's Unique Payment Model

Maryland hospitals operate under an All-Payer Rate Setting Model that differs from the rest of the United States.

These records were flagged and excluded from national payment benchmarking calculations.

### 4. Aggregated Hospital-Level Data

Each record represents an aggregated average for a Hospital–DRG combination.

No patient-level information is available within the dataset.

### 5. Non-Medicare Payment Is Not Purely Patient Cost

The non-Medicare payment component includes:

* Patient copays
* Deductibles
* Supplemental insurance payments
* Other third-party payer contributions

Therefore, it should not be interpreted solely as out-of-pocket patient spending.

### 6. Single-Year Analysis

This project analyzes a single year of Medicare data.

Trend analysis and year-over-year comparisons would require additional historical datasets.

### 7. Chargemaster Prices Are Not Real Prices

The billed charge field reflects hospital chargemaster prices.

These prices represent list prices and are often significantly higher than the amounts ultimately paid.

---

## Metric Definitions & Methodology

This page provides definitions and interpretation guidelines for the key metrics used throughout the dashboard.

**TOTAL MEDICARE SPEND**

*Total amount reimbursed by Medicare for inpatient hospital services annually.*

**TOTAL DISCHARGES**

*Total number of Medicare inpatient cases discharged by hospitals annually.*

**AVG MARKUP RATIO**

*Average ratio of hospital charges to payments received, indicating how much hospitals bill relative to actual reimbursement.*

**AVG MEDICARE COVERAGE %**

*Average percentage of total hospital payments funded by Medicare.*

**AVG CHARGE BILLED**

*Average amount billed by hospitals for an inpatient stay before reimbursements and payment adjustments.*

**AVG MEDICARE PAYMENT**

*Average amount reimbursed by Medicare per inpatient discharge.*

**AVG PATIENT BURDEN**

*Average amount paid by patients and secondary insurers beyond Medicare's contribution.*

**AVG UNCOLLECTED REVENUE**

*Average difference between hospital charges and total payments received per inpatient stay.*

**TOTAL UNCOLLECTED REVENUE**

*Total amount billed but not received by hospitals annually due to reimbursement adjustments and payment policies.*

**TOTAL CHARGE BILLED**

*Total amount billed by hospitals for inpatient services annually.*

**TOTAL PATIENT BURDEN**

*Total financial responsibility borne by patients and secondary insurers annually.*

**RURAL VS URBAN COVERAGE GAP**

*Difference in Medicare coverage percentage between rural and urban hospitals, highlighting geographic disparities in reimbursement patterns.*

**BEST MEDICARE COVERAGE STATE**

*State with the highest average share of hospital payments funded by Medicare.*

**HIGHEST MARKUP STATE**

*State where hospitals charge the highest multiple of the payments they ultimately receive.*

**TOTAL DRGs**

*Total number of unique Diagnosis Related Groups (DRGs) represented in the analysis.*

**MOST EXPENSIVE DRG**

*Diagnosis Related Group with the highest average billed charge per inpatient stay.*

**MOST FREQUENT DRG**

*Diagnosis Related Group with the highest number of inpatient discharges.*

**MAX DRG CHARGE**

*Highest average billed charge recorded among all Diagnosis Related Groups.*

**DRG (DIAGNOSIS RELATED GROUP)**

*A Medicare classification system that groups hospital cases with similar clinical conditions and expected treatment costs.*

---

## How to Run This Project

### Prerequisites

* PostgreSQL 14+
* pgAdmin 4
* Power BI Desktop
* CMS Medicare Inpatient Dataset (CSV)

### Step 1 — Download the Dataset

Download the Medicare Inpatient Hospitals dataset from CMS and select the required year.

### Step 2 — Create Database

```sql
CREATE DATABASE cms_medicare;
```

### Step 3 — Execute SQL Files

Run the SQL scripts in the following order:

```text
00_setup.sql
01_profiling.sql
02_cleaning.sql
03_star_schema.sql
```

### Step 4 — Import the Dataset

1. Open pgAdmin
2. Right-click `medicare_inpatient_raw`
3. Select **Import/Export Data**
4. Choose CSV format
5. Enable Header = Yes
6. Import the downloaded CMS file

### Step 5 — Connect Power BI

```text
Server: localhost
Database: cms_medicare
```

Load:

* dim_hospital
* dim_drg
* fact_medicare_payments

### Step 6 — Verify Relationships

```text
dim_hospital (1) ───── (*) fact_medicare_payments

dim_drg      (1) ───── (*) fact_medicare_payments
```

### Step 7 — Load DAX Measures

Create a dedicated Measures table and add all DAX measures used throughout the dashboard.

### Step 8 — Open Dashboard

Open the PBIX file and refresh the data model.

All dashboard pages should load successfully.

---

## Project Structure

```text
Medicare_Payment_Intelligence/
│
├── 00_setup.sql
├── 01_profiling.sql
├── 02_cleaning.sql
├── 03_star_schema.sql
│
├── Dashboard Screenshots/
│   ├── Executive Summary.png
│   ├── Geographic Analysis.png
│   └── DRG Analysis.png
│
├── Medicare_Intelligence_Dashboard.pbix
├── README.md
│
└── LICENSE
```

---

## Skills Demonstrated

* Data Profiling
* Data Cleaning
* Feature Engineering
* Healthcare Analytics
* Dimensional Modeling
* Star Schema Design
* PostgreSQL
* SQL
* DAX
* Power BI
* Business Intelligence
* Dashboard Design
* Data Storytelling

---

## Disclaimer

This project was created for educational and portfolio purposes.

Data originates from the Centers for Medicare & Medicaid Services (CMS) Public Use Files. All findings, interpretations, and visualizations are intended solely for analytical demonstration and should not be used for healthcare policy, reimbursement decisions, or financial forecasting without additional validation.
