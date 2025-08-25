CREATE DATABASE IF NOT EXISTS walmart_sales_analysis;
USE walmart_sales_analysis;
CREATE TABLE IF NOT EXISTS sales (
    invoice_id VARCHAR(50) PRIMARY KEY,
    branch CHAR(1) NOT NULL,
    city VARCHAR(50) NOT NULL,
    customer_type VARCHAR(50) NOT NULL,
    gender VARCHAR(10) NOT NULL,
    product_line VARCHAR(100) NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    quantity INT NOT NULL,
    tax_5 DECIMAL(10,2) NOT NULL,
    total DECIMAL(10,2) NOT NULL,
    date DATE NOT NULL,
    time TIME NOT NULL,
    payment VARCHAR(50) NOT NULL,
    cogs DECIMAL(10,2) NOT NULL,
    gross_margin_percentage DECIMAL(10,2) NOT NULL,
    gross_income DECIMAL(10,2) NOT NULL,
    rating DECIMAL(2,1)
); 
SHOW GLOBAL VARIABLES LIKE 'local_infile';
SHOW GLOBAL VARIABLES LIKE 'secure_file_priv';
WITH MonthlySales AS (
    SELECT
        branch,
        DATE_FORMAT(date, '%Y-%m') AS sales_month,
        SUM(total) AS monthly_total_sales
    FROM
        sales
    GROUP BY
        branch, sales_month
),
LaggedMonthlySales AS (
    SELECT
        branch,
        sales_month,
        monthly_total_sales,
        LAG(monthly_total_sales, 1, 0) OVER (PARTITION BY branch ORDER BY sales_month) AS previous_month_sales
    FROM
        MonthlySales
)
SELECT
    branch,
    SUM(CASE
        WHEN previous_month_sales > 0 THEN (monthly_total_sales - previous_month_sales) / previous_month_sales
        ELSE 0 -- Handle cases where previous month sales were zero to avoid division by zero
    END) AS total_growth_rate
FROM
    LaggedMonthlySales
GROUP BY
    branch
ORDER BY
    total_growth_rate DESC
LIMIT 1;
SELECT
    branch,
    product_line,
    SUM(gross_income) AS total_profit
FROM
    sales
GROUP BY
    branch, product_line
ORDER BY
    branch, total_profit DESC;
    SELECT
    s.branch,
    s.product_line,
    s.total_profit
FROM (
    SELECT
        branch,
        product_line,
        SUM(gross_income) AS total_profit,
        ROW_NUMBER() OVER (PARTITION BY branch ORDER BY SUM(gross_income) DESC) as rn
    FROM
        sales
    GROUP BY
        branch, product_line
) AS s
WHERE s.rn = 1;
WITH CustomerSpending AS (
    SELECT
        invoice_id, -- Use customer_id if available
        SUM(total) AS total_purchase_amount
    FROM
        sales
    GROUP BY
        invoice_id -- Use customer_id if available
),
SpendingTiers AS (
    SELECT
        invoice_id,
        total_purchase_amount,
        NTILE(3) OVER (ORDER BY total_purchase_amount) AS spending_tier_rank
    FROM
        CustomerSpending
)
SELECT
    invoice_id,
    total_purchase_amount,
    CASE
        WHEN spending_tier_rank = 3 THEN 'High Spender'
        WHEN spending_tier_rank = 2 THEN 'Medium Spender'
        ELSE 'Low Spender'
    END AS customer_segment
FROM
    SpendingTiers;
    WITH ProductLineStats AS (
    SELECT
        product_line,
        AVG(total) AS avg_sales,
        STDDEV(total) AS stddev_sales
    FROM
        sales
    GROUP BY
        product_line
)
SELECT
    s.invoice_id,
    s.product_line,
    s.total,
    pls.avg_sales,
    pls.stddev_sales
FROM
    sales s
JOIN
    ProductLineStats pls ON s.product_line = pls.product_line
WHERE
    s.total > (pls.avg_sales + (2 * pls.stddev_sales)) -- Sales more than 2 standard deviations above average
    OR s.total < (pls.avg_sales - (2 * pls.stddev_sales)); -- Sales more than 2 standard deviations below average
    SELECT
    city,
    payment,
    COUNT(payment) AS payment_count
FROM
    sales
GROUP BY
    city, payment
ORDER BY
    city, payment_count DESC;
    SELECT
    s.city,
    s.payment,
    s.payment_count
FROM (
    SELECT
        city,
        payment,
        COUNT(payment) AS payment_count,
        ROW_NUMBER() OVER (PARTITION BY city ORDER BY COUNT(payment) DESC) as rn
    FROM
        sales
    GROUP BY
        city, payment
) AS s
WHERE s.rn = 1;
SELECT
    DATE_FORMAT(date, '%Y-%m') AS sales_month,
    gender,
    SUM(total) AS total_sales
FROM
    sales
GROUP BY
    sales_month, gender
ORDER BY
    sales_month, gender;
    SELECT
    customer_type,
    product_line,
    SUM(total) AS total_sales
FROM
    sales
GROUP BY
    customer_type, product_line
ORDER BY
    customer_type, total_sales DESC;
    SELECT
    s.customer_type,
    s.product_line,
    s.total_sales
FROM (
    SELECT
        customer_type,
        product_line,
        SUM(total) AS total_sales,
        ROW_NUMBER() OVER (PARTITION BY customer_type ORDER BY SUM(total) DESC) as rn
    FROM
        sales
    GROUP BY
        customer_type, product_line
) AS s
WHERE s.rn = 1;
WITH CustomerPurchases AS (
    SELECT
        invoice_id,
        date AS purchase_date
    FROM
        sales
    GROUP BY -- Group by customer_id and date to get unique purchase dates per customer
        invoice_id, date
),
LaggedPurchases AS (
    SELECT
        invoice_id,
        purchase_date,
        LAG(purchase_date, 1) OVER (PARTITION BY invoice_id ORDER BY purchase_date) AS previous_purchase_date
    FROM
        CustomerPurchases
)
SELECT DISTINCT
    invoice_id
FROM
    LaggedPurchases
WHERE
    previous_purchase_date IS NOT NULL
    AND DATEDIFF(purchase_date, previous_purchase_date) <= 30;
    SELECT
    customer_id,
    SUM(total) AS total_sales_volume
FROM
    sales
GROUP BY
    customer_id
ORDER BY
    total_sales_volume DESC
LIMIT 5;
SELECT
    DAYNAME(date) AS day_of_week,
    SUM(total) AS total_sales
FROM
    sales
GROUP BY
    day_of_week
ORDER BY
    total_sales DESC;