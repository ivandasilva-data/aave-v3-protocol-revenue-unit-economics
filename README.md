# Aave V3 (Ethereum) — Protocol Revenue, Reserve Factor Unit Economics & Rate Correlation Analysis

![Static Badge](https://img.shields.io/badge/SQL-DuneSQL-orange) ![Static Badge](https://img.shields.io/badge/Python-Pandas_SciPy_Matplotlib-blue) ![Static Badge](https://img.shields.io/badge/Domain-DeFi_Unit_Economics-green)

> **Key Takeaway:** Between Feb 2023 and Nov 2026, Aave V3's five core Ethereum reserves generated **$1,120.19M ($1.12B) in estimated gross borrower interest** and **$128.53M in retained protocol revenue** across **$416.32B in gross borrow volume**, with **WETH ($48.12M; 37.44%)** out-earning USDT ($42.08M) in net protocol revenue due to its higher 15% Reserve Factor.

## Executive Summary
End-to-end financial and statistical analysis of **Aave V3** on **Ethereum Mainnet** (Feb 2023 – Nov 2026) combining **DuneSQL** (decoded `Pool_evt_ReserveDataUpdated` events and `lending.supply` / `lending.borrow` flows) with **Python (`Pandas`, `SciPy`, `Matplotlib`)** across the protocol's five core markets (`WETH`, `USDT`, `USDC`, `wstETH`, `WBTC`):

* **Reserve Factor Multiplier Makes WETH the Top Revenue Engine:** While **USDT** generated the highest cumulative gross borrower interest (**$420.76M**) and **USDC** maintained the highest average utilization (**85.59%**), **WETH** captured the largest share of retained treasury revenue (**$48.12M**, or **37.44%** of total protocol revenue) because its **15% Reserve Factor** retains 50% more per dollar of interest than the **10% Reserve Factor** on USDT (**$42.08M; 32.73%**) and USDC (**$37.13M; 28.89%**).
* **Clear Functional Split Between Debt Markets and Collateral Reserves:** Core borrowing markets (`WETH`, `USDT`, `USDC`) operated at **78%–86% average utilization** and generated **99.06%** of total protocol revenue. Conversely, `wstETH` (**13.77% utilization; 0.59% revenue share**) and `WBTC` (**7.30% utilization; 0.35% revenue share**) functioned primarily as collateral backing stablecoin and ETH debt.
* **Regime-Dependent Utilization–Rate Correlations Across Assets:** Observational Pearson correlation tests across 46 monthly periods reveal strong positive linear association between utilization and borrow APR in **WBTC (`r = +0.772, p = 3.47e-10`)** and a moderate negative correlation in **WETH (`r = -0.318, p = 0.031`)** reflecting shifting market regimes and liquidity expansion. Conversely, **USDC (`r = +0.090, p = 0.552`)** and **USDT (`r = +0.031, p = 0.840`)** exhibit near-zero linear correlation due to governance-adjusted interest rate slope parameters (*kink* updates) and macro liquidity shocks (such as the March 2023 banking crisis spike when USDT borrow APR surged to **27.78%**).

---

## Cumulative Market Unit Economics (Feb 2023 – Nov 2026)

| Reserve Asset | Reserve Factor | Gross Borrow Volume | Avg. Utilization | Mean Borrow APR | Mean Supply APR | Est. Gross Fees (USD) | Est. Protocol Revenue (USD) | % of Protocol Revenue |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **WETH** | 15% | $193.43B | 79.97% | 2.77% | 1.86% | $320.83M | **$48.12M** | **37.44%** |
| **USDT** | 10% | $113.17B | 78.09% | 6.69% | 5.06% | **$420.76M** | $42.08M | 32.73% |
| **USDC** | 10% | $96.64B | **85.59%** | 6.23% | 4.80% | $371.32M | $37.13M | 28.89% |
| **wstETH** | 15% | $7.13B | 13.77% | 0.30% | 0.03% | $5.02M | $0.75M | 0.59% |
| **WBTC** | 20% | $5.95B | 7.30% | 0.73% | 0.06% | $2.26M | $0.45M | 0.35% |
| **Total / Core 5** | — | **$416.32B** | — | — | — | **$1,120.19M** | **$128.53M** | **100.00%** |

---

## Visual & Statistical Analysis (Python)

### 1. Monthly Protocol Revenue Trajectory by Reserve
![Monthly Protocol Revenue](images/01_monthly_protocol_revenue.png)

### 2. Gross Borrower Interest vs. Protocol Revenue Retained
![Fees vs Protocol Revenue](images/02_fees_vs_protocol_revenue.png)

### 3. Interest Rate Model & Utilization–APR Distribution
![Utilization vs Borrow APR](images/03_utilization_vs_borrow_apr.png)

---

## Repository Structure & SQL Queries
* **Python Analysis & Plotting Script:** [`analyze_aave_unit_economics.py`](analyze_aave_unit_economics.py)
* **Query 1 — Monthly Rates & Spreads (`10^27` Ray Normalization):** [`sql/01_aave_v3_monthly_rates_and_spreads.sql`](sql/01_aave_v3_monthly_rates_and_spreads.sql)
* **Query 2 — Monthly Flows, Utilization & Fee Estimation:** [`sql/02_aave_v3_monthly_flows_and_revenue.sql`](sql/02_aave_v3_monthly_flows_and_revenue.sql)
* **Query 3 — Cumulative Market Unit Economics:** [`sql/03_aave_v3_market_unit_economics.sql`](sql/03_aave_v3_market_unit_economics.sql)

---

## Tech Stack & Methodological Limitations
* **Stack:** DuneSQL (Trino) over `aave_v3_ethereum.Pool_evt_ReserveDataUpdated`, `lending.supply`, and `lending.borrow`; statistical modeling and visualization in **Python (`Pandas`, `SciPy`, `Matplotlib`)**.
* **Signed Flow Semantics (`lending.supply` & `lending.borrow`):** Verified directly on Dune's standardized lending tables that inflows (`supply`, `borrow`) carry positive `amount_usd` values while outflows (`withdraw`, `repay`) carry negative `amount_usd` values, enabling direct net-flow aggregation via `SUM(amount_usd)`.
* **Ray Unit Normalization & Event-Based Averaging:** On-chain interest rates (`variableBorrowRate`, `liquidityRate`) are stored in 27-decimal `Ray` units and divided by `1e25` to express annualized percentage rates (`APR %`). Monthly APR figures represent event-level averages across `ReserveDataUpdated` emissions rather than time-weighted continuous integrals.
* **Month-End Balance & Revenue Approximation:** Active supply TVL and outstanding debt are approximated via cumulative USD net flows at each month's close (`SUM(amount_usd)` since Feb 2023), and monthly accrued interest is estimated via `Month-End Debt * (Avg Monthly APR / 12) * Reserve Factor` rather than exact block-by-block borrower accrual or time-weighted average balances.
* **Observational Correlation & Static Reserve Factors:** Pearson correlation metrics (`r`, `p-value`) measure observational linear association across monthly periods rather than causal percentage elasticity. Protocol revenue applies canonical Reserve Factors (`10%` USDC/USDT, `15%` WETH/wstETH, `20%` WBTC) and excludes flashloan and liquidation protocol fees.
