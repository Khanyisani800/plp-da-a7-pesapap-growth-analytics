-- ==========================================
-- PesaPap Growth Analytics SQL Queries (a - h)
-- ==========================================

-- Question a: Overall Post-Signup KPIs
SELECT
    COUNT(*) AS valid_txn_count,
    COUNT(DISTINCT t.user_id) AS active_users,
    ROUND(COALESCE(SUM(t.amount), 0), 2) AS total_volume,
    ROUND(COALESCE(AVG(t.amount), 0), 2) AS avg_txn_value
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date;

-- Question b: Performance by County
SELECT
    u.county,
    COUNT(DISTINCT u.user_id) AS users_count,
    COUNT(t.txn_id) AS txn_count,
    ROUND(COALESCE(SUM(t.amount), 0), 2) AS total_volume,
    ROUND(COALESCE(AVG(t.amount), 0), 2) AS avg_txn_value
FROM users u
LEFT JOIN transactions t
    ON u.user_id = t.user_id
   AND t.txn_date >= u.signup_date
GROUP BY u.county
ORDER BY total_volume DESC;

-- Question c: Performance by Acquisition Channel
SELECT
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id) AS users_count,
    COUNT(t.txn_id) AS txn_count,
    ROUND(COALESCE(SUM(t.amount), 0), 2) AS total_volume,
    ROUND(COALESCE(AVG(t.amount), 0), 2) AS avg_txn_value
FROM users u
LEFT JOIN transactions t
    ON u.user_id = t.user_id
   AND t.txn_date >= u.signup_date
GROUP BY u.acquisition_channel
ORDER BY total_volume DESC;

-- Question d: Performance by Product
SELECT
    t.product,
    COUNT(*) AS txn_count,
    COUNT(DISTINCT t.user_id) AS active_users,
    ROUND(COALESCE(SUM(t.amount), 0), 2) AS total_volume,
    ROUND(COALESCE(AVG(t.amount), 0), 2) AS avg_txn_value
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY t.product
ORDER BY total_volume DESC;

-- Question e: Top Users by Transaction Volume
SELECT
    u.user_id,
    u.county,
    u.acquisition_channel,
    u.signup_date,
    COUNT(t.txn_id) AS txn_count,
    ROUND(COALESCE(SUM(t.amount), 0), 2) AS total_volume
FROM users u
JOIN transactions t
    ON u.user_id = t.user_id
   AND t.txn_date >= u.signup_date
GROUP BY u.user_id, u.county, u.acquisition_channel, u.signup_date
ORDER BY total_volume DESC, txn_count DESC
LIMIT 20;

-- Question f: Onboarding Experiment Conversion by Group
SELECT
    e.group_name,
    COUNT(*) AS users_in_group,
    SUM(e.converted) AS conversions,
    ROUND(AVG(e.converted) * 100, 2) AS conversion_rate_pct
FROM experiment e
GROUP BY e.group_name
ORDER BY e.group_name;

-- Question g: Month-over-Month Volume Trend (CTE + LAG + CASE WHEN)
WITH monthly_vol AS (
    SELECT
        strftime('%Y-%m', t.txn_date) AS txn_month,
        COUNT(*) AS txn_count,
        ROUND(SUM(t.amount), 2) AS monthly_volume
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY strftime('%Y-%m', t.txn_date)
),
mom_calc AS (
    SELECT
        txn_month,
        txn_count,
        monthly_volume,
        LAG(monthly_volume) OVER (ORDER BY txn_month) AS prev_month_volume
    FROM monthly_vol
)
SELECT
    txn_month,
    txn_count,
    monthly_volume,
    prev_month_volume,
    ROUND(monthly_volume - prev_month_volume, 2) AS mom_abs_change,
    ROUND(((monthly_volume - prev_month_volume) / NULLIF(prev_month_volume, 0)) * 100, 2) AS mom_pct_change,
    CASE
        WHEN prev_month_volume IS NULL THEN 'Baseline Month'
        WHEN monthly_volume > prev_month_volume THEN 'Growth'
        WHEN monthly_volume < prev_month_volume THEN 'Contraction'
        ELSE 'Flat'
    END AS mom_trend
FROM mom_calc
ORDER BY txn_month;

-- Question h: Sequential User Repeat Cadence (CTE + LAG + CASE WHEN)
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
ORDER BY user_id, txn_date, txn_id;
