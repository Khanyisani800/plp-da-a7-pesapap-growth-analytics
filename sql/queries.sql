-- ============================================================================
-- DATA VALIDATION QUERY: Identify and quantify transactions occurring before
-- a user's signup_date (synthetic date-generation overlap issue).
-- ============================================================================
SELECT
    COUNT(*) AS total_transactions,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) AS pre_signup_txns,
    SUM(CASE WHEN t.txn_date >= u.signup_date THEN 1 ELSE 0 END) AS valid_post_signup_txns,
    ROUND(
        100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS pct_pre_signup
FROM transactions t
JOIN users u ON t.user_id = u.user_id;

-- ============================================================================
-- Question a: What is total transaction volume, transaction count, active
-- transacting users, and average transaction value (ATV) across valid
-- post-signup transactions?
-- ============================================================================
SELECT
    COUNT(*) AS txn_count,
    COUNT(DISTINCT t.user_id) AS active_users,
    ROUND(SUM(t.amount), 2) AS total_volume,
    ROUND(AVG(t.amount), 2) AS avg_txn_value
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date;

-- ============================================================================
-- Question b: Which counties generate the highest transaction volume and how
-- many users and transactions come from each county?
-- ============================================================================
SELECT
    u.county,
    COUNT(DISTINCT u.user_id) AS users_count,
    COUNT(t.txn_id) AS txn_count,
    COALESCE(ROUND(SUM(t.amount), 2), 0) AS total_volume
FROM users u
LEFT JOIN transactions t
    ON u.user_id = t.user_id
   AND t.txn_date >= u.signup_date
GROUP BY u.county
ORDER BY total_volume DESC;

-- ============================================================================
-- Question c: How does transaction volume, transaction count, and average
-- transaction value vary by product?
-- ============================================================================
SELECT
    t.product,
    COUNT(*) AS txn_count,
    COUNT(DISTINCT t.user_id) AS unique_users,
    ROUND(SUM(t.amount), 2) AS total_volume,
    ROUND(AVG(t.amount), 2) AS avg_txn_value
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY t.product
ORDER BY total_volume DESC;

-- ============================================================================
-- Question d: Which acquisition channels bring in the most users and the
-- highest post-signup transaction volume?
-- ============================================================================
SELECT
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id) AS signups,
    COUNT(DISTINCT CASE WHEN t.txn_date >= u.signup_date THEN t.user_id END) AS transacting_users,
    COALESCE(ROUND(SUM(CASE WHEN t.txn_date >= u.signup_date THEN t.amount END), 2), 0) AS total_volume
FROM users u
LEFT JOIN transactions t ON u.user_id = t.user_id
GROUP BY u.acquisition_channel
ORDER BY total_volume DESC;

-- ============================================================================
-- Question e: Which high-value products have a total transaction volume above
-- 500,000 (using HAVING after aggregation)?
-- ============================================================================
SELECT
    t.product,
    COUNT(*) AS txn_count,
    ROUND(SUM(t.amount), 2) AS total_volume
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY t.product
HAVING SUM(t.amount) > 500000
ORDER BY total_volume DESC;

-- ============================================================================
-- Question f: How do experiment groups A and B compare in user count,
-- converted users, and conversion rate?
-- ============================================================================
SELECT
    e.group_name AS experiment_group,
    COUNT(*) AS users_in_group,
    SUM(e.converted) AS converted_users,
    ROUND(100.0 * AVG(e.converted), 2) AS conversion_rate_pct
FROM experiment e
GROUP BY e.group_name
ORDER BY e.group_name;

-- ============================================================================
-- Question g: Using a CTE, CASE WHEN, and LAG, how does monthly transaction
-- volume change month-over-month and how is each month classified?
-- ============================================================================
WITH monthly_vol AS (
    SELECT
        strftime('%Y-%m', t.txn_date) AS txn_month,
        COUNT(*) AS txn_count,
        SUM(t.amount) AS monthly_volume
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY strftime('%Y-%m', t.txn_date)
),
monthly_with_lag AS (
    SELECT
        txn_month,
        txn_count,
        ROUND(monthly_volume, 2) AS monthly_volume,
        ROUND(LAG(monthly_volume) OVER (ORDER BY txn_month), 2) AS prev_month_volume,
        ROUND(monthly_volume - LAG(monthly_volume) OVER (ORDER BY txn_month), 2) AS mom_abs_change,
        ROUND(
            100.0 * (monthly_volume - LAG(monthly_volume) OVER (ORDER BY txn_month))
            / NULLIF(LAG(monthly_volume) OVER (ORDER BY txn_month), 0),
            2
        ) AS mom_pct_change
    FROM monthly_vol
)
SELECT
    txn_month,
    txn_count,
    monthly_volume,
    prev_month_volume,
    mom_abs_change,
    mom_pct_change,
    CASE
        WHEN prev_month_volume IS NULL THEN 'Baseline Month'
        WHEN monthly_volume > prev_month_volume THEN 'Growth'
        WHEN monthly_volume < prev_month_volume THEN 'Contraction'
        ELSE 'Flat'
    END AS mom_trend
FROM monthly_with_lag
ORDER BY txn_month;

-- ============================================================================
-- Question h: Using a CTE, CASE WHEN, and LAG, track each user's transactions
-- sequentially to classify repeat vs. first-time transactions and measure days
-- since their prior transaction.
-- ============================================================================
WITH ordered_txns AS (
    SELECT
        t.txn_id,
        t.user_id,
        t.txn_date,
        t.product,
        t.amount,
        LAG(t.txn_date) OVER (PARTITION BY t.user_id ORDER BY t.txn_date, t.txn_id) AS prev_txn_date,
        CAST(
            julianday(t.txn_date) - julianday(
                LAG(t.txn_date) OVER (PARTITION BY t.user_id ORDER BY t.txn_date, t.txn_id)
            ) AS INTEGER
        ) AS days_since_prev_txn
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
)
SELECT
    txn_id,
    user_id,
    txn_date,
    prev_txn_date,
    days_since_prev_txn,
    product,
    amount,
    CASE
        WHEN prev_txn_date IS NULL THEN 'First Transaction'
        WHEN days_since_prev_txn <= 7 THEN 'Repeat (<=7d)'
        WHEN days_since_prev_txn <= 30 THEN 'Repeat (8-30d)'
        ELSE 'Repeat (>30d)'
    END AS txn_cadence_bucket
FROM ordered_txns
ORDER BY user_id, txn_date, txn_id
LIMIT 100;
