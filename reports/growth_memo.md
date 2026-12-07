# Growth Memo: PesaPap Onboarding Experiment & Growth Performance

## Result
In the onboarding experiment (`n = 3,000` users across Groups A and B), Group B achieved a higher conversion rate than Group A, with a statistically significant lift (`p < 0.05`, rejecting H0) and a positive 95% confidence interval for the conversion gain. Across transaction data (`seed = 77`), user activity spans five Kenyan counties (`Nairobi`, `Mombasa`, `Kisumu`, `Nakuru`, `Eldoret`), four acquisition channels (`Referral`, `Social`, `Agent`, `Search`), and four products (`Airtime`, `Bill Pay`, `Send Money`, `Merchant Pay`), while RFM segmentation highlights high value concentration among `Champions` and retention shows partial-window effects in recent cohorts.

## Impact
Rolling out the simplified onboarding screen to incoming signups increases the share of users converting into active onboarding completion. Combined with targeted retention for `Champions` and win-back outreach for `At risk` users, higher conversion expands the top-of-funnel base that feeds downstream transaction volume across core payment products.

## Recommendation
**Recommend a controlled rollout of the Group B onboarding flow**, paired with weekly post-launch monitoring of conversion stability, repeat transaction rate (`LAG` cadence), and onboarding drop-off or compliance/KYC controls.

## Caveats
* **Synthetic date overlap:** In `generate_data.py`, `txn_date` (`2026-01-15` to `2026-06-13`) and `signup_date` (`2026-01-01` to `2026-04-30`) are generated independently, creating transactions dated before `signup_date`; these were identified, quantified, and filtered (`txn_date >= signup_date`) for behavioral analysis.
* **Incomplete trailing period:** Cohort retention cells reaching the end of the observed transaction window are flagged as incomplete and should not be read as true churn.
* **Experiment scope:** The simulation reflects random assignment on the generated cohort without external seasonality, channel-specific cost/CAC data, or downstream revenue per converted user.
