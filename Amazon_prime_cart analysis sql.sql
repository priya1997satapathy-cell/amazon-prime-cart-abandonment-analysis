/*
PROJECT: Amazon Prime Cart Abandonment
       & Customer Segmentation

DATABASE: Project
TABLE: cleaned_data_985
TOTAL RECORDS: 985

TOOLS: MySQL, Microsoft Excel

PURPOSE:
Analyse shopping behaviour, cart abandonment,
customer segments and potential revenue loss.
*/

-- =====================================================
-- SECTION 1: DATA VALIDATION AND CLEANING AUDIT
-- =====================================================

-- 1.1 Check table structure
DESCRIBE cleaned_data_985;


-- 1.2 Check total records and missing values
SELECT
    COUNT(*) AS Total_Records,
    SUM(Session_Duration_Mins IS NULL) AS Missing_Duration,
    SUM(Total_Cart_Value IS NULL) AS Missing_Cart_Value,
    SUM(Prime_Member_Status = 'Unknown') AS Unknown_Prime_Status,
    SUM(Device_Type = 'Unknown') AS Unknown_Device,
    SUM(Traffic_source = 'Unknown') AS Unknown_Traffic_Source
FROM cleaned_data_985;


-- 1.3 Check duplicate Session_IDs
SELECT
    Session_ID,
    COUNT(*) AS Duplicate_Count
FROM cleaned_data_985
GROUP BY Session_ID
HAVING COUNT(*) > 1;


-- =====================================================
-- SECTION 2: SHOPPING FUNNEL ANALYSIS
-- =====================================================

-- 2.1 Count sessions at each final drop-off stage

SELECT
    Drop_off_Stage,
    COUNT(*) AS Total_Sessions
FROM cleaned_data_985
GROUP BY Drop_off_Stage
ORDER BY
    CASE Drop_off_Stage
        WHEN 'Homepage' THEN 1
        WHEN 'Product Page' THEN 2
        WHEN 'Cart' THEN 3
        WHEN 'Checkout' THEN 4
        WHEN 'Payment' THEN 5
        WHEN 'Success' THEN 6
        ELSE 7
    END;


-- 2.2 Calculate sessions reaching each funnel stage

SELECT
    COUNT(*) AS Total_Sessions,
    SUM(Stage_order >= 1) AS Homepage,
    SUM(Stage_order >= 2) AS Product_Page,
    SUM(Stage_order >= 3) AS Cart,
    SUM(Stage_order >= 4) AS Checkout,
    SUM(Stage_order >= 5) AS Payment,
    SUM(Stage_order = 6) AS Success
FROM cleaned_data_985;


-- 2.3 Calculate stage-wise drop-off rates

WITH Funnel AS (
    SELECT
        SUM(Stage_order >= 1) AS Homepage,
        SUM(Stage_order >= 2) AS Product_Page,
        SUM(Stage_order >= 3) AS Cart,
        SUM(Stage_order >= 4) AS Checkout,
        SUM(Stage_order >= 5) AS Payment,
        SUM(Stage_order = 6) AS Success
    FROM cleaned_data_985
)

SELECT
    'Homepage to Product Page' AS Funnel_Stage,
    Homepage AS Previous_Stage,
    Product_Page AS Current_Stage,
    ROUND((Homepage - Product_Page) * 100.0 / Homepage, 2)
        AS Dropoff_Rate
FROM Funnel

UNION ALL

SELECT
    'Product Page to Cart', Product_Page, Cart,
    ROUND((Product_Page - Cart) * 100.0 / Product_Page, 2)
FROM Funnel

UNION ALL

SELECT
    'Cart to Checkout', Cart, Checkout,
    ROUND((Cart - Checkout) * 100.0 / Cart, 2)
FROM Funnel

UNION ALL

SELECT
    'Checkout to Payment', Checkout, Payment,
    ROUND((Checkout - Payment) * 100.0 / Checkout, 2)
FROM Funnel

UNION ALL

SELECT
    'Payment to Success', Payment, Success,
    ROUND((Payment - Success) * 100.0 / Payment, 2)
FROM Funnel;


-- =====================================================
-- SECTION 3: BUSINESS PERFORMANCE KPIs
-- =====================================================

-- 3.1 Overall conversion rate and cart abandonment rate

SELECT
    COUNT(*) AS Total_Sessions,

    SUM(Drop_off_Stage = 'Success') AS Successful_Sessions,

    ROUND(
        SUM(Drop_off_Stage = 'Success') * 100.0 / COUNT(*), 2
    ) AS Overall_Conversion_Rate,

    SUM(`Cart session` = 1) AS Cart_Sessions,

    SUM(Is_abonded = 1) AS Abandoned_Cart_Sessions,

    ROUND(
        SUM(Is_abonded = 1) * 100.0 /
        NULLIF(SUM(`Cart session` = 1), 0), 2
    ) AS Cart_Abandonment_Rate

FROM cleaned_data_985;


-- 3.2 Average abandoned cart value and revenue at risk

SELECT
    COUNT(*) AS Total_Abandoned_Carts,

    SUM(Value_flag = 'OK') AS Valid_Abandoned_Carts,

    ROUND(
        SUM(
            CASE
                WHEN Value_flag = 'OK'
                THEN Total_Cart_Value
                ELSE 0
            END
        ), 2
    ) AS Revenue_At_Risk,

    ROUND(
        AVG(
            CASE
                WHEN Value_flag = 'OK'
                THEN Total_Cart_Value
            END
        ), 2
    ) AS Average_Abandoned_Cart_Value

FROM cleaned_data_985
WHERE Is_abonded = 1;


-- 3.3 Average session duration by customer outcome

SELECT
    CASE
        WHEN Drop_off_Stage = 'Success' THEN 'Purchasers'
        WHEN Is_abonded = 1 THEN 'Abandoned'
        ELSE 'Non-abandoned'
    END AS Customer_Outcome,

    COUNT(*) AS Total_Sessions,

    ROUND(AVG(Session_Duration_Mins), 2)
        AS Average_Duration_Mins

FROM cleaned_data_985
GROUP BY Customer_Outcome;


-- =====================================================
-- SECTION 4: CUSTOMER BEHAVIOUR ANALYSIS
-- =====================================================

-- 4.1 Prime vs Non-Prime cart abandonment

SELECT
    Prime_Member_Status,

    SUM(`Cart session` = 1) AS Cart_Sessions,

    SUM(
        CASE
            WHEN `Cart session` = 1 AND Is_abonded = 1
            THEN 1 ELSE 0
        END
    ) AS Abandoned_Carts,

    ROUND(
        SUM(
            CASE
                WHEN `Cart session` = 1 AND Is_abonded = 1
                THEN 1 ELSE 0
            END
        ) * 100.0 /
        NULLIF(SUM(`Cart session` = 1), 0),
        2
    ) AS Abandonment_Rate

FROM cleaned_data_985
WHERE Prime_Member_Status IN ('Prime', 'Non-Prime')
GROUP BY Prime_Member_Status;


-- 4.2 Customer segment analysis

SELECT
    Customer_segment,

    COUNT(*) AS Total_Sessions,

    SUM(Is_abonded = 1) AS Abandoned_Carts,

    ROUND(
        SUM(
            CASE
                WHEN Is_abonded = 1 AND Value_flag = 'OK'
                THEN Total_Cart_Value
                ELSE 0
            END
        ), 2
    ) AS Revenue_At_Risk

FROM cleaned_data_985
GROUP BY Customer_segment
ORDER BY Revenue_At_Risk DESC;


-- =====================================================
-- SECTION 5: DEVICE AND TRAFFIC-SOURCE ANALYSIS
-- =====================================================

-- 5.1 Device-wise cart abandonment

SELECT
    Device_Type,

    SUM(`Cart session` = 1) AS Cart_Sessions,

    SUM(
        CASE
            WHEN `Cart session` = 1 AND Is_abonded = 1
            THEN 1 ELSE 0
        END
    ) AS Abandoned_Carts,

    ROUND(
        SUM(
            CASE
                WHEN `Cart session` = 1 AND Is_abonded = 1
                THEN 1 ELSE 0
            END
        ) * 100.0 /
        NULLIF(SUM(`Cart session` = 1), 0),
        2
    ) AS Abandonment_Rate

FROM cleaned_data_985
GROUP BY Device_Type
ORDER BY Abandonment_Rate DESC;


-- 5.2 Traffic-source-wise cart abandonment

SELECT
    Traffic_source,

    SUM(`Cart session` = 1) AS Cart_Sessions,

    SUM(
        CASE
            WHEN `Cart session` = 1 AND Is_abonded = 1
            THEN 1 ELSE 0
        END
    ) AS Abandoned_Carts,

    ROUND(
        SUM(
            CASE
                WHEN `Cart session` = 1 AND Is_abonded = 1
                THEN 1 ELSE 0
            END
        ) * 100.0 /
        NULLIF(SUM(`Cart session` = 1), 0),
        2
    ) AS Abandonment_Rate

FROM cleaned_data_985
GROUP BY Traffic_source
ORDER BY Abandonment_Rate DESC;

