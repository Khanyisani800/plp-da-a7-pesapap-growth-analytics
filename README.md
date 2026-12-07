# PesaPap Growth Analytics (`plp-da-a7-pesapap-growth-analytics`)

End-to-end growth, SQL, customer retention, and onboarding A/B experiment analysis for **PesaPap**, a Kenyan digital-payments start-up.

## Project Summary
This project generates the synthetic PesaPap dataset (`seed = 77`), loads it into a SQLite database (`pesapap.db`), runs analytical SQL queries (`sql/queries.sql`), and produces a KPI scorecard, RFM segmentation, cohort retention analysis, A/B test evaluation, and an executive growth memo in `pesapap_analysis.ipynb` and `reports/growth_memo.md`.

## Tables & Keys
* **`users`** (`3,000` rows)
  * **Primary Key:** `user_id`
  * **Columns:** `user_id`, `signup_date`, `county`, `acquisition_channel`
* **`transactions`** (`12,000` rows)
  * **Primary Key:** `txn_id`
  * **Foreign Key:** `user_id` -> `users.user_id`
  * **Columns:** `txn_id`, `user_id`, `txn_date`, `product`, `amount`
* **`experiment`** (`3,000` rows)
  * **Primary Key:** `user_id` (1:1 with `users.user_id`)
  * **Foreign Key:** `user_id` -> `users.user_id`
  * **Columns:** `user_id`, `group`, `converted`

## How to Run
1. Install dependencies: `pip install -r requirements.txt`
2. Generate the CSV datasets: `python generate_data.py`
3. Open `pesapap_analysis.ipynb`, **restart the kernel**, and **run all cells from top to bottom** so `pesapap.db` is built, all SQL queries execute via `pd.read_sql`, and all outputs remain saved.

## Headline Recommendation
**Proceed with a staged rollout of the simplified onboarding screen (Group B)** while monitoring post-onboarding transaction quality and fraud/KYC controls, and note that transaction dates prior to `signup_date` in the synthetic generator require filtering/flagging in production pipelines.
