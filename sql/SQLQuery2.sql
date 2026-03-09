CREATE DATABASE ABC_Supermarket_DW;
GO
USE ABC_Supermarket_DW;
GO

-- Create Dimension Tables
-- ── DIM DATE ─────────────────────────────────────────────
CREATE TABLE Dim_Date (
    Date_Key        INT PRIMARY KEY,  -- format: YYYYMMDD
    Full_Date       DATE,
    Day             INT,
    Month           INT,
    Month_Name      VARCHAR(20),
    Quarter         INT,
    Year            INT,
    Week_Number     INT,
    Is_Weekend      BIT
);

-- ── DIM PRODUCT ──────────────────────────────────────────
CREATE TABLE Dim_Product (
    Product_Key     INT IDENTITY(1,1) PRIMARY KEY,
    Product_ID      VARCHAR(10),
    ABC_Category    VARCHAR(20),   -- A/B/C from our SQL analysis
    Movement_Type   VARCHAR(20)    -- Fast/Slow moving
);

-- ── DIM STORE ────────────────────────────────────────────
CREATE TABLE Dim_Store (
    Store_Key       INT IDENTITY(1,1) PRIMARY KEY,
    Store_ID        VARCHAR(10),
    Warehouse_ID    VARCHAR(10)
);

-- ── DIM SUPPLIER ─────────────────────────────────────────
CREATE TABLE Dim_Supplier (
    Supplier_Key    INT IDENTITY(1,1) PRIMARY KEY,
    Supplier_ID     VARCHAR(10),
    Supplier_Name   VARCHAR(100),
    Lead_Time_Days  INT,
    Order_Frequency VARCHAR(20),
    Supplier_Grade  VARCHAR(25)    -- A/B/C from our clustering
);

-- Create Fact Tables
-- ── FACT SALES ───────────────────────────────────────────
CREATE TABLE Fact_Sales (
    Sale_Key        INT IDENTITY(1,1) PRIMARY KEY,
    Date_Key        INT FOREIGN KEY REFERENCES Dim_Date(Date_Key),
    Product_Key     INT FOREIGN KEY REFERENCES Dim_Product(Product_Key),
    Store_Key       INT FOREIGN KEY REFERENCES Dim_Store(Store_Key),
    Quantity_Sold   INT,
    Revenue         DECIMAL(10,2)
);

-- ── FACT INVENTORY ───────────────────────────────────────
CREATE TABLE Fact_Inventory (
    Inventory_Key   INT IDENTITY(1,1) PRIMARY KEY,
    Date_Key        INT FOREIGN KEY REFERENCES Dim_Date(Date_Key),
    Product_Key     INT FOREIGN KEY REFERENCES Dim_Product(Product_Key),
    Store_Key       INT FOREIGN KEY REFERENCES Dim_Store(Store_Key),
    Stock_Level     INT,
    Reorder_Level   INT,
    Stock_Status    VARCHAR(20)    -- Healthy/Understocked/Overstocked
);

-- ── FACT ORDERS ──────────────────────────────────────────
CREATE TABLE Fact_Orders (
    Order_Key           INT IDENTITY(1,1) PRIMARY KEY,
    Date_Key            INT FOREIGN KEY REFERENCES Dim_Date(Date_Key),
    Product_Key         INT FOREIGN KEY REFERENCES Dim_Product(Product_Key),
    Supplier_Key        INT FOREIGN KEY REFERENCES Dim_Supplier(Supplier_Key),
    Quantity            INT,
    Actual_Lead_Time    INT,
    On_Time_Flag        BIT        -- 1=on time, 0=delayed
);