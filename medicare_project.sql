-- Drop table if already exists
DROP TABLE IF EXISTS medicare_inpatient_raw;

-- Create raw data table matching CMS source CSV column order
CREATE TABLE medicare_inpatient_raw (
    Rndrng_Prvdr_CCN          VARCHAR(6)      NOT NULL,
    Rndrng_Prvdr_Org_Name     TEXT            NOT NULL,
    Rndrng_Prvdr_City         VARCHAR(100),
    Rndrng_Prvdr_St           TEXT,
    Rndrng_Prvdr_State_FIPS   INTEGER,
    Rndrng_Prvdr_Zip5         VARCHAR(5),
    Rndrng_Prvdr_State_Abrvtn CHAR(2),
    Rndrng_Prvdr_RUCA         NUMERIC(4,1),
    Rndrng_Prvdr_RUCA_Desc    TEXT,
    DRG_Cd                    INTEGER,
    DRG_Desc                  TEXT,
    Tot_Dschrgs               INTEGER,
    Avg_Submtd_Cvrd_Chrg      NUMERIC(12,2),
    Avg_Tot_Pymt_Amt          NUMERIC(12,2),
    Avg_Mdcr_Pymt_Amt         NUMERIC(12,2),

    PRIMARY KEY (Rndrng_Prvdr_CCN, DRG_Cd)
);

-- Preview raw data
SELECT * FROM medicare_inpatient_raw;

-- Confirm total rows loaded, Expected: 145,879
SELECT COUNT(*) AS total_rows
FROM medicare_inpatient_raw;

-- Null audit across all 15 columns — Result: 0 nulls
SELECT
    SUM(CASE WHEN Rndrng_Prvdr_CCN IS NULL THEN 1 ELSE 0 END) AS null_ccn,
    SUM(CASE WHEN Rndrng_Prvdr_Org_Name IS NULL THEN 1 ELSE 0 END) AS null_hospital_name,
    SUM(CASE WHEN Rndrng_Prvdr_City IS NULL THEN 1 ELSE 0 END) AS null_city,
    SUM(CASE WHEN Rndrng_Prvdr_St IS NULL THEN 1 ELSE 0 END) AS null_street,
    SUM(CASE WHEN Rndrng_Prvdr_State_FIPS IS NULL THEN 1 ELSE 0 END) AS null_fips,
    SUM(CASE WHEN Rndrng_Prvdr_Zip5 IS NULL THEN 1 ELSE 0 END) AS null_zip,
    SUM(CASE WHEN Rndrng_Prvdr_State_Abrvtn IS NULL THEN 1 ELSE 0 END) AS null_state,
    SUM(CASE WHEN Rndrng_Prvdr_RUCA IS NULL THEN 1 ELSE 0 END) AS null_ruca,
    SUM(CASE WHEN Rndrng_Prvdr_RUCA_Desc IS NULL THEN 1 ELSE 0 END) AS null_ruca_desc,
    SUM(CASE WHEN DRG_Cd IS NULL THEN 1 ELSE 0 END) AS null_drg_code,
    SUM(CASE WHEN DRG_Desc IS NULL THEN 1 ELSE 0 END) AS null_drg_desc,
    SUM(CASE WHEN Tot_Dschrgs IS NULL THEN 1 ELSE 0 END) AS null_discharges,
    SUM(CASE WHEN Avg_Submtd_Cvrd_Chrg IS NULL THEN 1 ELSE 0 END) AS null_charge,
    SUM(CASE WHEN Avg_Tot_Pymt_Amt IS NULL THEN 1 ELSE 0 END) AS null_total_payment,
    SUM(CASE WHEN Avg_Mdcr_Pymt_Amt IS NULL THEN 1 ELSE 0 END) AS null_medicare_payment
FROM medicare_inpatient_raw;


-- Count unique hospitals, states and DRG codes — Result: 2906, 51, 540
SELECT 
    COUNT(DISTINCT Rndrng_Prvdr_CCN) AS unique_hospitals,
    COUNT(DISTINCT Rndrng_Prvdr_State_Abrvtn) AS unique_states,
    COUNT(DISTINCT DRG_Cd) AS unique_drg_codes
FROM medicare_inpatient_raw;


-- Financial distribution across all payment columns — avg charge $96K, avg payment $19K, avg medicare payment $15K
SELECT
    MIN(Avg_Submtd_Cvrd_Chrg) AS min_charge,
    MAX(Avg_Submtd_Cvrd_Chrg) AS max_charge,
    ROUND(AVG(Avg_Submtd_Cvrd_Chrg),2) AS avg_charge,
    MIN(Avg_Tot_Pymt_Amt) AS min_total_payment,
    MAX(Avg_Tot_Pymt_Amt) AS max_total_payment,
    ROUND(AVG(Avg_Tot_Pymt_Amt),2) AS avg_total_payment,
    MIN(Avg_Mdcr_Pymt_Amt) AS min_medicare_payment,
    MAX(Avg_Mdcr_Pymt_Amt) AS max_medicare_payment,
    ROUND(AVG(Avg_Mdcr_Pymt_Amt),2) AS avg_medicare_payment
FROM medicare_inpatient_raw;


-- Count low volume records (11-20 discharges) — statistically unreliable per CMS methodology
SELECT COUNT(*) AS low_volume_records
FROM medicare_inpatient_raw
WHERE Tot_Dschrgs BETWEEN 11 AND 20;


-- Count Maryland rows — uses different payment model, must be flagged
SELECT 
    COUNT(*)                                              AS maryland_rows,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) 
    FROM medicare_inpatient_raw), 2)                      AS maryland_pct
FROM medicare_inpatient_raw
WHERE Rndrng_Prvdr_State_Abrvtn = 'MD';


-- Top 5 DRGs by total discharge volume — Septicemia leads nationally
SELECT 
    DRG_Cd,
    DRG_Desc,
    SUM(Tot_Dschrgs) AS total_discharges
FROM medicare_inpatient_raw
GROUP BY DRG_Cd, DRG_Desc
ORDER BY total_discharges DESC
LIMIT 5;


-- Financial anomaly check — Medicare payment should never exceed total payment
SELECT COUNT(*) AS anomaly_rows
FROM medicare_inpatient_raw
WHERE Avg_Mdcr_Pymt_Amt > Avg_Tot_Pymt_Amt;


-- ZIP code quality check — values under 5 chars have lost leading zeros
SELECT COUNT(*) AS short_zip_rows
FROM medicare_inpatient_raw
WHERE LENGTH(Rndrng_Prvdr_Zip5) < 5;


-- Check if any city names have casing issues 
SELECT DISTINCT Rndrng_Prvdr_City
FROM medicare_inpatient_raw
WHERE Rndrng_Prvdr_City != INITCAP(Rndrng_Prvdr_City)
ORDER BY Rndrng_Prvdr_City;


-- Side by side comparison of original vs fixed casing — only runs if above returns results
SELECT DISTINCT
    Rndrng_Prvdr_City             AS city_original,
    INITCAP(Rndrng_Prvdr_City)    AS city_clean
FROM medicare_inpatient_raw
WHERE Rndrng_Prvdr_City != INITCAP(Rndrng_Prvdr_City)
LIMIT 10;


-- Verify Maryland flag logic before applying to view
SELECT 
    Rndrng_Prvdr_CCN,
    Rndrng_Prvdr_Org_Name,
    Rndrng_Prvdr_State_Abrvtn,
    CASE 
        WHEN Rndrng_Prvdr_State_Abrvtn = 'MD' 
        THEN 'All-Payer Model - Exclude from Benchmarks'
        ELSE 'Standard Medicare FFS'
    END AS payment_model_flag
FROM medicare_inpatient_raw
WHERE Rndrng_Prvdr_State_Abrvtn = 'MD'
LIMIT 5;


-- Verify volume reliability tiers before applying to view
SELECT 
    Tot_Dschrgs,
    CASE 
        WHEN Tot_Dschrgs BETWEEN 11 AND 20 THEN 'Low - Use Caution'
        WHEN Tot_Dschrgs BETWEEN 21 AND 50 THEN 'Moderate'
        ELSE 'High Confidence'
    END AS volume_reliability
FROM medicare_inpatient_raw
ORDER BY Tot_Dschrgs ASC
LIMIT 10;


-- Count records per volume reliability tier — Low: 73616, Moderate: 51177, High: 21086
SELECT 
    CASE 
        WHEN Tot_Dschrgs BETWEEN 11 AND 20 THEN 'Low - Use Caution'
        WHEN Tot_Dschrgs BETWEEN 21 AND 50 THEN 'Moderate'
        ELSE 'High Confidence'
    END AS volume_reliability,
    COUNT(*) AS record_count
FROM medicare_inpatient_raw
GROUP BY volume_reliability
ORDER BY record_count DESC;


-- First RUCA classification attempt — integer thresholds missed decimal values like 7.1, 7.2
SELECT 
    Rndrng_Prvdr_RUCA,
    CASE 
        WHEN Rndrng_Prvdr_RUCA <= 3 THEN 'Urban'
        WHEN Rndrng_Prvdr_RUCA <= 7 THEN 'Suburban'
        ELSE 'Rural'
    END AS area_classification,
    COUNT(*) AS record_count
FROM medicare_inpatient_raw
GROUP BY Rndrng_Prvdr_RUCA, area_classification
ORDER BY Rndrng_Prvdr_RUCA;


-- Corrected RUCA classification — decimal thresholds fix 7.1/7.2, code 99 = Unclassified
SELECT 
    Rndrng_Prvdr_RUCA,
    CASE
        WHEN Rndrng_Prvdr_RUCA <= 3.9  THEN 'Urban'
        WHEN Rndrng_Prvdr_RUCA <= 7.9  THEN 'Suburban'
        WHEN Rndrng_Prvdr_RUCA <= 10.9 THEN 'Rural'
        ELSE 'Unclassified'
    END AS area_classification,
    COUNT(*) AS record_count
FROM medicare_inpatient_raw
GROUP BY Rndrng_Prvdr_RUCA, area_classification
ORDER BY Rndrng_Prvdr_RUCA;


-- Verify all derived financial metrics before applying to view
SELECT 
    Avg_Submtd_Cvrd_Chrg,
    Avg_Tot_Pymt_Amt,
    Avg_Mdcr_Pymt_Amt,
    ROUND(Avg_Tot_Pymt_Amt - Avg_Mdcr_Pymt_Amt, 2) AS avg_non_medicare_payment,
    ROUND(Avg_Submtd_Cvrd_Chrg - Avg_Tot_Pymt_Amt, 2) AS uncollected_revenue,
    ROUND(Avg_Submtd_Cvrd_Chrg / NULLIF(Avg_Tot_Pymt_Amt,0),2) AS markup_ratio,
    ROUND(Avg_Mdcr_Pymt_Amt / NULLIF(Avg_Tot_Pymt_Amt,0)*100,2) AS medicare_coverage_pct,
    ROUND(Tot_Dschrgs * Avg_Mdcr_Pymt_Amt, 2) AS total_medicare_spend,
    ROUND(Tot_Dschrgs * (Avg_Tot_Pymt_Amt - Avg_Mdcr_Pymt_Amt), 2) AS total_patient_burden
FROM medicare_inpatient_raw
LIMIT 5;

-- Drop existing view if it exists before recreating
DROP VIEW IF EXISTS medicare_inpatient_cleaned;

-- Create cleaned view with readable column names and derived metrics
-- Raw table stays untouched — all transformations applied here
CREATE VIEW medicare_inpatient_cleaned AS
SELECT
    -- Hospital identity
    Rndrng_Prvdr_CCN AS hospital_unique_id,
    Rndrng_Prvdr_Org_Name AS hospital_name,
    Rndrng_Prvdr_City AS city,
    Rndrng_Prvdr_St AS street_address,
    Rndrng_Prvdr_State_Abrvtn AS state_code,
    Rndrng_Prvdr_State_FIPS AS numeric_state_code,
    Rndrng_Prvdr_Zip5 AS zip_code,

    -- Area classification
    Rndrng_Prvdr_RUCA AS area_classification_number,
    Rndrng_Prvdr_RUCA_Desc AS area_classification_description,
    CASE
        WHEN Rndrng_Prvdr_RUCA <= 3.9  THEN 'Urban'
        WHEN Rndrng_Prvdr_RUCA <= 7.9  THEN 'Suburban'
        WHEN Rndrng_Prvdr_RUCA <= 10.9 THEN 'Rural'
        ELSE 'Unclassified'
    END AS area_classification,

    -- Diagnosis
    DRG_Cd AS diagnosis_code,
    DRG_Desc AS diagnosis_description,

    -- Core metrics
    Tot_Dschrgs AS total_patients_discharged,
    Avg_Submtd_Cvrd_Chrg AS average_amount_billed,
    Avg_Tot_Pymt_Amt AS average_total_payment_received,
    Avg_Mdcr_Pymt_Amt AS average_medicare_payment,

    -- Derived financial metrics
    ROUND(Avg_Tot_Pymt_Amt - Avg_Mdcr_Pymt_Amt, 2) AS avg_non_medicare_payment,
    ROUND(Avg_Submtd_Cvrd_Chrg - Avg_Tot_Pymt_Amt, 2) AS avg_uncollected_revenue,
    ROUND(Avg_Submtd_Cvrd_Chrg / NULLIF(Avg_Tot_Pymt_Amt, 0), 2) AS markup_ratio,
    ROUND(Avg_Mdcr_Pymt_Amt / NULLIF(Avg_Tot_Pymt_Amt, 0) * 100, 2) AS medicare_coverage_pct,
    ROUND(Tot_Dschrgs * Avg_Mdcr_Pymt_Amt, 2) AS total_medicare_spend,
    ROUND(Tot_Dschrgs * (Avg_Tot_Pymt_Amt - Avg_Mdcr_Pymt_Amt), 2) AS total_patient_burden,

    -- Flags
    CASE
        WHEN Rndrng_Prvdr_State_Abrvtn = 'MD'
        THEN 'All-Payer Model - Exclude from Benchmarks'
        ELSE 'Standard Medicare FFS'
    END AS payment_model_flag,
	
    CASE
        WHEN Tot_Dschrgs BETWEEN 11 AND 20 THEN 'Low - Use Caution'
        WHEN Tot_Dschrgs BETWEEN 21 AND 50 THEN 'Moderate'
        ELSE 'High Confidence'
    END AS volume_reliability

FROM medicare_inpatient_raw;

-- Verify view created correctly
SELECT * FROM medicare_inpatient_cleaned LIMIT 5;

-- Create hospital dimension table — one row per unique hospital
CREATE TABLE dim_hospital AS
SELECT DISTINCT
    hospital_unique_id,
    hospital_name,
    city,
    street_address,
    state_code,
    numeric_state_code,
    zip_code,
    area_classification_number,
    area_classification
FROM medicare_inpatient_cleaned;

-- Create diagnosis dimension table — one row per unique DRG code
CREATE TABLE dim_drg AS
SELECT DISTINCT
    diagnosis_code,
    diagnosis_description
FROM medicare_inpatient_cleaned;

-- Create fact table — one row per hospital per diagnosis
CREATE TABLE fact_medicare_payments AS
SELECT
    hospital_unique_id,
    diagnosis_code,
    total_patients_discharged,
    average_amount_billed,
    average_total_payment_received,
    average_medicare_payment,
    avg_non_medicare_payment,
    avg_uncollected_revenue,
    markup_ratio,
    medicare_coverage_pct,
    total_medicare_spend,
    total_patient_burden,
    payment_model_flag,
    volume_reliability
FROM medicare_inpatient_cleaned;

-- Add primary key to hospital dimension
ALTER TABLE dim_hospital
ADD PRIMARY KEY (hospital_unique_id);

-- Add primary key to DRG dimension
ALTER TABLE dim_drg
ADD PRIMARY KEY (diagnosis_code);

-- Add composite primary key to fact table — one row = one hospital + one diagnosis
ALTER TABLE fact_medicare_payments
ADD PRIMARY KEY (hospital_unique_id, diagnosis_code);

-- Add foreign key linking fact table to hospital dimension
ALTER TABLE fact_medicare_payments
ADD CONSTRAINT fk_hospital
FOREIGN KEY (hospital_unique_id) REFERENCES dim_hospital(hospital_unique_id);

-- Add foreign key linking fact table to DRG dimension
ALTER TABLE fact_medicare_payments
ADD CONSTRAINT fk_drg
FOREIGN KEY (diagnosis_code) REFERENCES dim_drg(diagnosis_code);

-- Verify all three tables loaded correctly — Expected: 2906, 540, 145879
SELECT COUNT(*) AS hospital_count FROM dim_hospital;
SELECT COUNT(*) AS drg_count      FROM dim_drg;
SELECT COUNT(*) AS fact_count     FROM fact_medicare_payments;

-- Add full state name column to hospital dimension for readable visuals in Power BI
ALTER TABLE dim_hospital
ADD COLUMN state_full_name VARCHAR(50);

-- Populate full state names from 2-letter state codes
UPDATE dim_hospital SET state_full_name = CASE state_code
    WHEN 'AL' THEN 'Alabama'
    WHEN 'AK' THEN 'Alaska'
    WHEN 'AZ' THEN 'Arizona'
    WHEN 'AR' THEN 'Arkansas'
    WHEN 'CA' THEN 'California'
    WHEN 'CO' THEN 'Colorado'
    WHEN 'CT' THEN 'Connecticut'
    WHEN 'DE' THEN 'Delaware'
    WHEN 'DC' THEN 'District of Columbia'
    WHEN 'FL' THEN 'Florida'
    WHEN 'GA' THEN 'Georgia'
    WHEN 'HI' THEN 'Hawaii'
    WHEN 'ID' THEN 'Idaho'
    WHEN 'IL' THEN 'Illinois'
    WHEN 'IN' THEN 'Indiana'
    WHEN 'IA' THEN 'Iowa'
    WHEN 'KS' THEN 'Kansas'
    WHEN 'KY' THEN 'Kentucky'
    WHEN 'LA' THEN 'Louisiana'
    WHEN 'ME' THEN 'Maine'
    WHEN 'MD' THEN 'Maryland'
    WHEN 'MA' THEN 'Massachusetts'
    WHEN 'MI' THEN 'Michigan'
    WHEN 'MN' THEN 'Minnesota'
    WHEN 'MS' THEN 'Mississippi'
    WHEN 'MO' THEN 'Missouri'
    WHEN 'MT' THEN 'Montana'
    WHEN 'NE' THEN 'Nebraska'
    WHEN 'NV' THEN 'Nevada'
    WHEN 'NH' THEN 'New Hampshire'
    WHEN 'NJ' THEN 'New Jersey'
    WHEN 'NM' THEN 'New Mexico'
    WHEN 'NY' THEN 'New York'
    WHEN 'NC' THEN 'North Carolina'
    WHEN 'ND' THEN 'North Dakota'
    WHEN 'OH' THEN 'Ohio'
    WHEN 'OK' THEN 'Oklahoma'
    WHEN 'OR' THEN 'Oregon'
    WHEN 'PA' THEN 'Pennsylvania'
    WHEN 'RI' THEN 'Rhode Island'
    WHEN 'SC' THEN 'South Carolina'
    WHEN 'SD' THEN 'South Dakota'
    WHEN 'TN' THEN 'Tennessee'
    WHEN 'TX' THEN 'Texas'
    WHEN 'UT' THEN 'Utah'
    WHEN 'VT' THEN 'Vermont'
    WHEN 'VA' THEN 'Virginia'
    WHEN 'WA' THEN 'Washington'
    WHEN 'WV' THEN 'West Virginia'
    WHEN 'WI' THEN 'Wisconsin'
    WHEN 'WY' THEN 'Wyoming'
    ELSE state_code
END;

-- Add shortened DRG description column for readable chart labels in Power BI
ALTER TABLE dim_drg
ADD COLUMN drg_short_desc VARCHAR(60);

-- Populate short description — DRG code + first 30 chars of description
UPDATE dim_drg
SET drg_short_desc = 'DRG ' || diagnosis_code::TEXT || ': ' || LEFT(diagnosis_description, 30) || '...';

-- Verify short descriptions look correct
SELECT
    diagnosis_code,
    diagnosis_description,
    drg_short_desc
FROM dim_drg
LIMIT 5;