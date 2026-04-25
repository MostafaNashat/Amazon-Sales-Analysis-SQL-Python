---- رفع الداتا من البايثون
---from sqlalchemy import create_engine

--engine = create_engine(
 --   "mssql+pyodbc://DESKTOP-VHBF7U2\\mosta:@DESKTOP-VHBF7U2/amazon?driver=ODBC+Driver+17+for+SQL+Server&trusted_connection=yes"
--)

--df.to_sql("amazon_products", con=engine, if_exists="replace", index=False)

--print("Done!")
----
SELECT COUNT(*) FROM amazon_products;

SELECT TOP 5 *
FROM amazon_products;

-- ============================================================
-- SECTION 0.1: First look at the data
-- ============================================================

SELECT TOP 5 *
FROM amazon_products;
-- ============================================================
-- SECTION 0.2: How many rows do we have?
-- ============================================================

SELECT COUNT(*) AS total_rows
FROM amazon_products;
-- ============================================================
-- SECTION 0.3: Column names and data types
-- ============================================================

SELECT 
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'amazon_products';
-- ============================================================
-- SECTION 0.4: Check for NULL values
-- ============================================================

SELECT
    SUM(CASE WHEN product_id       IS NULL THEN 1 ELSE 0 END) AS null_product_id,
    SUM(CASE WHEN product_name     IS NULL THEN 1 ELSE 0 END) AS null_product_name,
    SUM(CASE WHEN discounted_price IS NULL THEN 1 ELSE 0 END) AS null_discounted_price,
    SUM(CASE WHEN actual_price     IS NULL THEN 1 ELSE 0 END) AS null_actual_price,
    SUM(CASE WHEN rating           IS NULL THEN 1 ELSE 0 END) AS null_rating,
    SUM(CASE WHEN rating_count     IS NULL THEN 1 ELSE 0 END) AS null_rating_count
FROM amazon_products;
-- ============================================================
-- SECTION 0.5: Check for duplicate product_ids
-- ============================================================

SELECT 
    product_id,
    COUNT(*) AS occurrences
FROM amazon_products
GROUP BY product_id
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;

-- ============================================================
-- SECTION 1.1: Overall numeric summary
-- ============================================================
select
round(max(discounted_price), 2) as max_price,
round(min(discounted_price), 2) as min_price,
round(avg(discounted_price), 2) as avg_price,


round(max(discount_percentage), 2) as max_discount,
round(min(discount_percentage), 2) as min_discount,
round(max(discount_percentage), 2) as avg_discount,


round(max(rating), 2) as max_rating,
round(min(rating), 2) as min_rating,
round(max(rating), 2) as avg_rating,


round(max(rating_count), 2) as max_reviews,
round(min(rating_count), 2) as min_reviews,
round(max(cast(rating_count as FLOAT)), 0) as avg_reviews

from dbo.amazon_products;

-- ============================================================
-- SECTION 1.2: Unique categories and products
-- ============================================================

SELECT 
    COUNT(DISTINCT main_category)   AS unique_categories,
    COUNT(DISTINCT product_id)      AS unique_products
FROM amazon_products;

-- ============================================================
-- SECTION 2.1: Category performance summary
-- ============================================================

SELECT
    main_category,
    COUNT(*)                                AS product_count,
    ROUND(AVG(rating), 2)                   AS avg_rating,
    ROUND(AVG(discount_percentage), 1)      AS avg_discount_pct,
    ROUND(AVG(discounted_price), 0)         AS avg_selling_price,
    ROUND(AVG(actual_price), 0)             AS avg_original_price,
    SUM(rating_count)                       AS total_reviews
FROM amazon_products
GROUP BY main_category
ORDER BY product_count DESC;

-- ============================================================
-- SECTION 2.2: Which category has the highest average rating?
-- ============================================================

SELECT TOP 1
    main_category,
    ROUND(AVG(rating), 2) AS avg_rating
FROM amazon_products
GROUP BY main_category
ORDER BY avg_rating DESC;

-- ============================================================
-- SECTION 2.3: Which category gives the biggest discounts?
-- ============================================================

SELECT
    main_category,
    ROUND(AVG(discount_percentage), 1) AS avg_discount,
    MAX(discount_percentage)           AS max_discount
FROM amazon_products
GROUP BY main_category
ORDER BY avg_discount DESC;

SELECT TOP 10
    product_name,
    actual_price,
    discounted_price,
    actual_price - discounted_price AS saving_amount,
    discount_percentage
FROM amazon_products
ORDER BY saving_amount DESC;

-- ============================================================
-- SECTION 3.2: Average saving amount per category
-- ============================================================
SELECT
    main_category,
    ROUND(AVG(saving_amount), 0) AS avg_saving_amount,
    ROUND(AVG(discount_percentage), 1)             AS avg_discount_pct
FROM amazon_products
GROUP BY main_category
ORDER BY avg_saving_amount DESC;

-- ============================================================
-- SECTION 3.3: Price segmentation using NTILE
-- تقسيم المنتجات لـ 4 مجموعات سعرية متساوية
-- ============================================================

SELECT
    price_quartile,
    COUNT(*)                               AS product_count,
    ROUND(MIN(discounted_price), 0)        AS min_price,
    ROUND(MAX(discounted_price), 0)        AS max_price,
    ROUND(AVG(rating), 2)                  AS avg_rating,
    ROUND(AVG(discount_percentage), 1)     AS avg_discount
FROM (
    SELECT *,
        NTILE(4) OVER (ORDER BY discounted_price) AS price_quartile
    FROM amazon_products
) t
GROUP BY price_quartile
ORDER BY price_quartile;

-- ============================================================
-- SECTION 4: DISCOUNT ANALYSIS
-- How does discounting affect product performance?
-- ============================================================
 
-- 4.1 | Discount tier segmentation using CASE WHEN
SELECT
    discount_tier_new,
    COUNT(*)                                    AS product_count,
    ROUND(AVG(rating), 2)                       AS avg_rating,
    ROUND(AVG(CAST(rating_count AS FLOAT)), 0)  AS avg_reviews
FROM (
    SELECT
        rating,
        rating_count,
        discount_percentage,
        CASE
            WHEN discount_percentage BETWEEN 0  AND 20 THEN '1 - Low      (0-20%)'
            WHEN discount_percentage BETWEEN 21 AND 40 THEN '2 - Moderate (21-40%)'
            WHEN discount_percentage BETWEEN 41 AND 60 THEN '3 - High     (41-60%)'
            WHEN discount_percentage BETWEEN 61 AND 80 THEN '4 - Very High(61-80%)'
            ELSE                                            '5 - Extreme  (81-100%)'
        END AS discount_tier_new
    FROM amazon_products
) t
GROUP BY discount_tier_new
ORDER BY discount_tier_new;

 
-- 4.2 | Does higher discount mean lower rating?
-- Checking correlation direction between discount and rating
SELECT
    CASE
        WHEN discount_percentage BETWEEN 0  AND 20  THEN '1 - Low      (0-20%)'
        WHEN discount_percentage BETWEEN 21 AND 40  THEN '2 - Moderate (21-40%)'
        WHEN discount_percentage BETWEEN 41 AND 60  THEN '3 - High     (41-60%)'
        WHEN discount_percentage BETWEEN 61 AND 80  THEN '4 - Very High(61-80%)'
        ELSE                                             '5 - Extreme  (81-100%)'
    END AS discount_tier,
    ROUND(AVG(CAST(rating AS FLOAT)), 3) AS avg_rating
FROM amazon_products
GROUP BY
    CASE
        WHEN discount_percentage BETWEEN 0  AND 20  THEN '1 - Low      (0-20%)'
        WHEN discount_percentage BETWEEN 21 AND 40  THEN '2 - Moderate (21-40%)'
        WHEN discount_percentage BETWEEN 41 AND 60  THEN '3 - High     (41-60%)'
        WHEN discount_percentage BETWEEN 61 AND 80  THEN '4 - Very High(61-80%)'
        ELSE                                             '5 - Extreme  (81-100%)'
    END
ORDER BY discount_tier;
 
-- ============================================================
-- SECTION 5: RATING ANALYSIS
-- What makes a well-rated product?
-- ============================================================
 
-- 5.1 | Rating distribution
SELECT
    CAST(rating AS FLOAT)   AS rating_value,
    COUNT(*)                AS product_count
FROM amazon_products
GROUP BY CAST(rating AS FLOAT)
ORDER BY rating_value;
 
-- 5.2 | Top 10 products by raw rating (with at least 1000 reviews)
SELECT TOP 10
    product_name,
    main_category,
    CAST(rating AS FLOAT)   AS rating,
    rating_count,
    discounted_price
FROM amazon_products
WHERE rating_count >= 1000
ORDER BY CAST(rating AS FLOAT) DESC, rating_count DESC;
 
-- 5.3 | Top 10 products by weighted score
-- weighted_score = rating x LOG(1 + rating_count)
-- This rewards products that are both highly rated AND widely reviewed
SELECT TOP 10
    product_name,
    main_category,
    CAST(rating AS FLOAT)                                   AS rating,
    rating_count,
    discounted_price,
    ROUND(
        CAST(rating AS FLOAT) * LOG(1 + rating_count)
    , 2)                                                    AS weighted_score
FROM amazon_products
ORDER BY weighted_score DESC;
 
-- ============================================================
-- SECTION 6: CTE (Common Table Expression)
-- Clean, readable multi-step analysis
-- ============================================================
 
-- 6.1 | Category ranking by weighted score using CTE
WITH category_scores AS (
    SELECT
        main_category,
        COUNT(*)                                                AS total_products,
        ROUND(AVG(CAST(rating AS FLOAT)), 2)                   AS avg_rating,
        ROUND(
            AVG(CAST(rating AS FLOAT) * LOG(1 + rating_count))
        , 2)                                                    AS avg_weighted_score
    FROM amazon_products
    GROUP BY main_category
)
SELECT
    main_category,
    total_products,
    avg_rating,
    avg_weighted_score,
    RANK() OVER (ORDER BY avg_weighted_score DESC)  AS category_rank
FROM category_scores
ORDER BY category_rank;
 
-- 6.2 | Products above their category average rating using CTE
WITH category_avg AS (
    SELECT
        main_category,
        AVG(CAST(rating AS FLOAT)) AS cat_avg_rating
    FROM amazon_products
    GROUP BY main_category
)
SELECT
    p.product_name,
    p.main_category,
    CAST(p.rating AS FLOAT)     AS product_rating,
    ROUND(c.cat_avg_rating, 2)  AS category_avg_rating,
    ROUND(CAST(p.rating AS FLOAT) - c.cat_avg_rating, 2) AS above_avg_by
FROM amazon_products p
JOIN category_avg c ON p.main_category = c.main_category
WHERE CAST(p.rating AS FLOAT) > c.cat_avg_rating
ORDER BY above_avg_by DESC;
 
-- ============================================================
-- SECTION 7: WINDOW FUNCTIONS
-- Advanced ranking and running totals
-- ============================================================
 
-- 7.1 | Rank products within each category by rating
SELECT
    product_name,
    main_category,
    CAST(rating AS FLOAT)                                           AS rating,
    rating_count,
    RANK() OVER (
        PARTITION BY main_category
        ORDER BY CAST(rating AS FLOAT) DESC, rating_count DESC
    )                                                               AS rank_in_category
FROM amazon_products
ORDER BY main_category, rank_in_category;
 
-- 7.2 | Running total of products by category (sorted by product count)
SELECT
    main_category,
    product_count,
    SUM(product_count) OVER (ORDER BY product_count DESC) AS running_total
FROM (
    SELECT
        main_category,
        COUNT(*) AS product_count
    FROM amazon_products
    GROUP BY main_category
) t
ORDER BY product_count DESC;
 
-- ============================================================
-- SECTION 8: RISK ANALYSIS
-- Finding problematic products
-- ============================================================
 
-- 8.1 | Risk products: high discount + low rating + enough reviews
-- These are products where sellers use heavy discounts to push low quality items
SELECT
    product_id,
    product_name,
    main_category,
    discount_percentage,
    CAST(rating AS FLOAT)   AS rating,
    rating_count,
    discounted_price
FROM amazon_products
WHERE discount_percentage  >= 60
  AND CAST(rating AS FLOAT) < 3.5
  AND rating_count          > 100
ORDER BY discount_percentage DESC;
 
-- 8.2 | Count of risk products per category
SELECT
    main_category,
    COUNT(*) AS risk_product_count
FROM amazon_products
WHERE discount_percentage  >= 60
  AND CAST(rating AS FLOAT) < 3.5
  AND rating_count          > 100
GROUP BY main_category
ORDER BY risk_product_count DESC;
 
-- 8.3 | Overpriced products: actual price far above category average
WITH cat_avg_price AS (
    SELECT
        main_category,
        AVG(actual_price) AS avg_actual_price
    FROM amazon_products
    GROUP BY main_category
)
SELECT
    p.product_name,
    p.main_category,
    p.actual_price,
    ROUND(c.avg_actual_price, 0)                        AS category_avg_price,
    ROUND(p.actual_price - c.avg_actual_price, 0)       AS price_above_avg
FROM amazon_products p
JOIN cat_avg_price c ON p.main_category = c.main_category
WHERE p.actual_price > c.avg_actual_price * 2
ORDER BY price_above_avg DESC;
 
-- ============================================================
-- SECTION 9: FINAL SUMMARY VIEW
-- One query to summarize everything
-- ============================================================
 
SELECT
    main_category                                           AS category,
    COUNT(*)                                                AS total_products,
    ROUND(AVG(CAST(rating AS FLOAT)), 2)                    AS avg_rating,
    ROUND(AVG(discount_percentage), 1)                      AS avg_discount_pct,
    ROUND(AVG(discounted_price), 0)                         AS avg_selling_price,
    ROUND(AVG(actual_price - discounted_price), 0)          AS avg_saving,
    SUM(rating_count)                                       AS total_reviews,
    ROUND(AVG(CAST(rating AS FLOAT) * LOG(1 + rating_count)), 2) AS avg_weighted_score
FROM amazon_products
GROUP BY main_category
ORDER BY avg_weighted_score DESC;
 
-- ============================================================
-- END OF ANALYSIS
-- ============================================================