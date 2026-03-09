CREATE DATABASE ABC_Supermarket;
GO

USE ABC_Supermarket;
GO

--Query 1 — Fast Moving & Slow Moving Products
-- Total quantity sold per product over the entire period
SELECT 
    Product_ID,
    SUM(Quantity_Sold)  AS Total_Qty_Sold,
    SUM(Revenue)        AS Total_Revenue,
    COUNT(*)            AS Num_Transactions,
    CASE 
        WHEN SUM(Quantity_Sold) >= 1000 THEN 'Fast Moving'
        WHEN SUM(Quantity_Sold) BETWEEN 500 AND 999 THEN 'Medium Moving'
        ELSE 'Slow Moving'
    END AS Product_Category
FROM sales_data
GROUP BY Product_ID
ORDER BY Total_Qty_Sold DESC;


--Query 2 — Products Below Reorder Level (Needs Restocking)
-- Products where current stock is below the reorder threshold
SELECT 
    i.Product_ID,
    i.Store_ID,
    i.Warehouse_ID,
    i.Stock_Level,
    i.Reorder_Level,
    i.Reorder_Level - i.Stock_Level  AS Deficit,
    s.Supplier_Name,
    s.Lead_Time_Days,
    s.Order_Frequency
FROM inventory_data i
LEFT JOIN suppliers_data s ON i.Product_ID = s.Product_ID
WHERE i.Stock_Level < i.Reorder_Level
ORDER BY Deficit DESC;

--Query 3 — Supplier Lead Time Analysis
-- Compare promised vs actual lead times per supplier
SELECT 
    s.Supplier_ID,
    s.Supplier_Name,
    s.Product_ID,
    s.Lead_Time_Days                        AS Promised_Lead_Time,
    AVG(po.Actual_Lead_Time)                AS Avg_Actual_Lead_Time,
    AVG(po.Actual_Lead_Time) - s.Lead_Time_Days  AS Delay,
    COUNT(po.Order_ID)                      AS Total_Orders,
    CASE 
        WHEN AVG(po.Actual_Lead_Time) - s.Lead_Time_Days > 2 THEN '⚠ Unreliable'
        ELSE '✔ Reliable'
    END AS Supplier_Status
FROM suppliers_data s
LEFT JOIN purchase_orders_data po ON s.Supplier_ID = po.Supplier_ID
GROUP BY s.Supplier_ID, s.Supplier_Name, s.Product_ID, s.Lead_Time_Days
ORDER BY Delay DESC;

--Query 4 — Monthly Sales Trend per Product
-- Useful later for forecasting context
SELECT
    Product_ID,
    FORMAT(Sale_Date, 'yyyy-MM')    AS Sale_Month,
    SUM(Quantity_Sold)              AS Monthly_Qty,
    SUM(Revenue)                    AS Monthly_Revenue
FROM sales_data
GROUP BY Product_ID, FORMAT(Sale_Date, 'yyyy-MM')
ORDER BY Product_ID, Sale_Month;


--Query 5 — Overstocked Products (Carrying Cost Risk)
-- Products with stock WAY above reorder level = money sitting idle
SELECT
    i.Product_ID,
    i.Store_ID,
    i.Warehouse_ID,
    i.Stock_Level,
    i.Reorder_Level,
    i.Stock_Level - i.Reorder_Level     AS Excess_Stock,
    ROUND((i.Stock_Level - i.Reorder_Level) * 0.02, 2) AS Est_Carrying_Cost,
    CASE
        WHEN i.Stock_Level >= i.Reorder_Level * 3 THEN 'Severely Overstocked'
        WHEN i.Stock_Level >= i.Reorder_Level * 2 THEN 'Overstocked'
        ELSE 'Acceptable'
    END AS Stock_Status
FROM inventory_data i
WHERE i.Stock_Level > i.Reorder_Level
ORDER BY Excess_Stock DESC;

-- Query 6 — Stock vs Sales Velocity (Stockout Risk)
-- How many days will current stock last based on avg daily sales?
SELECT
    i.Product_ID,
    i.Store_ID,
    i.Stock_Level,
    ROUND(AVG(s.Quantity_Sold), 2)                              AS Avg_Daily_Sales,
    ROUND(i.Stock_Level / NULLIF(AVG(s.Quantity_Sold), 0), 1)  AS Days_Of_Stock_Left,
    CASE
        WHEN i.Stock_Level / NULLIF(AVG(s.Quantity_Sold), 0) <= 7  THEN '🔴 Critical'
        WHEN i.Stock_Level / NULLIF(AVG(s.Quantity_Sold), 0) <= 14 THEN '🟡 Warning'
        ELSE '🟢 Healthy'
    END AS Stock_Health
FROM inventory_data i
JOIN sales_data s ON i.Product_ID = s.Product_ID
              AND i.Store_ID  = s.Store_ID
GROUP BY i.Product_ID, i.Store_ID, i.Stock_Level
ORDER BY Days_Of_Stock_Left ASC;

-- Query 7 — Best & Worst Performing Stores
-- Which stores are driving the most revenue and volume?
SELECT
    Store_ID,
    COUNT(DISTINCT Product_ID)      AS Unique_Products_Sold,
    SUM(Quantity_Sold)              AS Total_Units_Sold,
    SUM(Revenue)                    AS Total_Revenue,
    ROUND(AVG(Revenue), 2)          AS Avg_Revenue_Per_Sale,
    RANK() OVER (ORDER BY SUM(Revenue) DESC) AS Revenue_Rank
FROM sales_data
GROUP BY Store_ID
ORDER BY Total_Revenue DESC;


-- Query 8 — Supplier Reliability Scorecard
-- Full supplier scorecard combining lead time, order volume and reliability
SELECT
    s.Supplier_ID,
    s.Supplier_Name,
    s.Lead_Time_Days                            AS Promised_Lead_Time,
    COUNT(po.Order_ID)                          AS Total_Orders,
    SUM(po.Quantity)                            AS Total_Units_Supplied,
    AVG(po.Actual_Lead_Time)                    AS Avg_Actual_Lead_Time,
    MAX(po.Actual_Lead_Time)                    AS Worst_Lead_Time,
    MIN(po.Actual_Lead_Time)                    AS Best_Lead_Time,
    SUM(CASE WHEN po.Actual_Lead_Time <= s.Lead_Time_Days 
             THEN 1 ELSE 0 END)                 AS On_Time_Deliveries,
    ROUND(
        100.0 * SUM(CASE WHEN po.Actual_Lead_Time <= s.Lead_Time_Days 
                         THEN 1 ELSE 0 END) 
        / NULLIF(COUNT(po.Order_ID), 0), 1
    )                                           AS On_Time_Pct,
    CASE
        WHEN ROUND(100.0 * SUM(CASE WHEN po.Actual_Lead_Time <= s.Lead_Time_Days 
                                    THEN 1 ELSE 0 END)
                   / NULLIF(COUNT(po.Order_ID), 0), 1) >= 80 THEN 'A - Excellent'
        WHEN ROUND(100.0 * SUM(CASE WHEN po.Actual_Lead_Time <= s.Lead_Time_Days 
                                    THEN 1 ELSE 0 END)
                   / NULLIF(COUNT(po.Order_ID), 0), 1) >= 60 THEN 'B - Average'
        ELSE                                                       'C - Poor'
    END AS Supplier_Grade
FROM suppliers_data s
LEFT JOIN purchase_orders_data po ON s.Supplier_ID = po.Supplier_ID
GROUP BY s.Supplier_ID, s.Supplier_Name, s.Lead_Time_Days
ORDER BY On_Time_Pct DESC;

--Query 9 — Reorder Urgency Report (Actionable)
-- Combines stock deficit + supplier lead time to flag urgent reorders
SELECT
    i.Product_ID,
    i.Store_ID,
    i.Stock_Level,
    i.Reorder_Level,
    i.Reorder_Level - i.Stock_Level         AS Deficit,
    s.Supplier_Name,
    s.Lead_Time_Days,
    s.Order_Frequency,
    DATEADD(DAY, s.Lead_Time_Days, CAST(GETDATE() AS DATE)) AS Expected_Arrival,
    CASE
        WHEN i.Stock_Level = 0                          THEN '🔴 Out of Stock'
        WHEN i.Stock_Level < i.Reorder_Level * 0.5     THEN '🟠 Urgent Reorder'
        WHEN i.Stock_Level < i.Reorder_Level            THEN '🟡 Reorder Soon'
        ELSE                                                 '🟢 OK'
    END AS Urgency
FROM inventory_data i
LEFT JOIN suppliers_data s ON i.Product_ID = s.Product_ID
WHERE i.Stock_Level < i.Reorder_Level
ORDER BY 
    CASE 
        WHEN i.Stock_Level = 0                      THEN 1
        WHEN i.Stock_Level < i.Reorder_Level * 0.5  THEN 2
        ELSE 3
    END,
    Deficit DESC;

    --Query 10 — Revenue Contribution by Product (ABC Analysis)

  -- Step 1: calculate revenue per product
-- Step 2: calculate cumulative % in a second CTE
WITH product_revenue AS (
    SELECT
        Product_ID,
        SUM(Revenue)                                         AS Total_Revenue,
        ROUND(100.0 * SUM(Revenue) / SUM(SUM(Revenue)) 
              OVER (), 2)                                    AS Revenue_Pct
    FROM sales_data
    GROUP BY Product_ID
),
cumulative AS (
    SELECT
        Product_ID,
        Total_Revenue,
        Revenue_Pct,
        ROUND(SUM(Revenue_Pct) OVER (ORDER BY Total_Revenue DESC), 2) AS Cumulative_Pct
    FROM product_revenue
)
SELECT
    Product_ID,
    Total_Revenue,
    Revenue_Pct,
    Cumulative_Pct,
    CASE
        WHEN Cumulative_Pct <= 70 THEN 'A - High Value'
        WHEN Cumulative_Pct <= 90 THEN 'B - Medium Value'
        ELSE                           'C - Low Value'
    END AS ABC_Category
FROM cumulative
ORDER BY Total_Revenue DESC;
