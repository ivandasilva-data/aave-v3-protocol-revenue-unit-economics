import os

import matplotlib.pyplot as plt
import matplotlib.ticker as mticker
import numpy as np
import pandas as pd
from scipy import stats

os.makedirs("images", exist_ok=True)

df_rates = pd.read_csv("data/01_aave_v3_monthly_rates_and_spreads.csv")
df_flows = pd.read_csv("data/02_aave_v3_monthly_flows_and_revenue.csv")
df_markets = pd.read_csv("data/03_aave_v3_market_unit_economics.csv")

df_rates["month"] = pd.to_datetime(df_rates["month"])
df_flows["month"] = pd.to_datetime(df_flows["month"])

print("=== 1. CUMULATIVE PROTOCOL UNIT ECONOMICS (FEB 2023 - NOV 2026) ===")
print(df_markets.to_string(index=False))
print(f"\nTotal Gross Borrow ($B): {df_markets['total_gross_borrow_billions_usd'].sum():.2f}")
print(f"Total Est. Gross Interest Fees ($M): {df_markets['est_cum_gross_fees_millions_usd'].sum():.2f}")
print(f"Total Est. Protocol Revenue ($M): {df_markets['est_cum_protocol_rev_millions_usd'].sum():.2f}")

print("\n=== 2. STATISTICAL ELASTICITY: UTILIZATION RATE VS. BORROW APR ===")
for sym in ["USDC", "USDT", "WETH", "WBTC", "wstETH"]:
    sub = df_flows[df_flows["symbol"] == sym].dropna(subset=["est_utilization_pct", "avg_borrow_apr_pct"])
    r_val, p_val = stats.pearsonr(sub["est_utilization_pct"], sub["avg_borrow_apr_pct"])
    r_sup, p_sup = stats.pearsonr(sub["avg_supply_apr_pct"], sub["est_supply_tvl_millions_usd"])
    print(f"{sym:6s} | Util vs Borrow APR: r = {r_val:+.3f} (p = {p_val:.4e}) | Supply APR vs TVL: r = {r_sup:+.3f} (p = {p_sup:.4e})")

plt.style.use("seaborn-v0_8-darkgrid")
colors = {"WETH": "#627EEA", "USDT": "#26A17B", "USDC": "#2775CA", "wstETH": "#00A3FF", "WBTC": "#F7931A"}

# --- CHART 1: Monthly Protocol Revenue Stacked Area / Bar ---
pivot_rev = df_flows.pivot(index="month", columns="symbol", values="est_monthly_protocol_rev_millions_usd").fillna(0)
ordered_cols = ["WETH", "USDT", "USDC", "wstETH", "WBTC"]
pivot_rev = pivot_rev[ordered_cols]

fig, ax = plt.subplots(figsize=(12, 6), dpi=150)
ax.stackplot(pivot_rev.index, [pivot_rev[c] for c in ordered_cols], labels=ordered_cols, colors=[colors[c] for c in ordered_cols], alpha=0.88)
ax.set_title("Aave V3 (Ethereum) — Estimated Monthly Protocol Revenue by Reserve ($M USD)", fontsize=14, fontweight="bold", pad=14)
ax.set_ylabel("Est. Protocol Revenue ($ Millions USD)", fontsize=11)
ax.yaxis.set_major_formatter(mticker.StrMethodFormatter("${x:,.1f}M"))
ax.legend(loc="upper left", frameon=True, title="Reserve Asset")
plt.tight_layout()
plt.savefig("images/01_monthly_protocol_revenue.png")
plt.close()

# --- CHART 2: Gross Interest Fees vs. Protocol Revenue by Market ---
fig, ax = plt.subplots(figsize=(10, 5.5), dpi=150)
x = np.arange(len(df_markets))
width = 0.36
rects1 = ax.bar(x - width/2, df_markets["est_cum_gross_fees_millions_usd"], width, label="Est. Gross Borrower Fees ($M)", color="#4C72B0")
rects2 = ax.bar(x + width/2, df_markets["est_cum_protocol_rev_millions_usd"], width, label="Est. Protocol Revenue Retained ($M)", color="#DD8452")

ax.set_title("Aave V3 — Gross Interest Fees vs. Protocol Revenue Retained by Market", fontsize=13, fontweight="bold", pad=14)
ax.set_xticks(x)
ax.set_xticklabels(df_markets["symbol"], fontsize=11, fontweight="bold")
ax.set_ylabel("Cumulative USD ($ Millions)", fontsize=11)
ax.yaxis.set_major_formatter(mticker.StrMethodFormatter("${x:,.0f}M"))
ax.legend(frameon=True)

for rect in rects1:
    h = rect.get_height()
    ax.annotate(f"${h:.1f}M", xy=(rect.get_x() + rect.get_width()/2, h), xytext=(0, 3), textcoords="offset points", ha="center", va="bottom", fontsize=9)
for rect in rects2:
    h = rect.get_height()
    ax.annotate(f"${h:.1f}M", xy=(rect.get_x() + rect.get_width()/2, h), xytext=(0, 3), textcoords="offset points", ha="center", va="bottom", fontsize=9, fontweight="bold")

plt.tight_layout()
plt.savefig("images/02_fees_vs_protocol_revenue.png")
plt.close()

# --- CHART 3: Utilization Rate vs. Borrow APR (Kinked Interest Rate Curve) ---
fig, ax = plt.subplots(figsize=(10, 6), dpi=150)
for sym in ["USDC", "USDT", "WETH", "WBTC", "wstETH"]:
    sub = df_flows[(df_flows["symbol"] == sym) & (df_flows["est_utilization_pct"] <= 105)]
    ax.scatter(sub["est_utilization_pct"], sub["avg_borrow_apr_pct"], label=sym, color=colors[sym], alpha=0.75, s=45, edgecolors="white", linewidth=0.5)

ax.set_title("Aave V3 Interest Rate Model — Utilization Rate (%) vs. Borrow APR (%)", fontsize=13, fontweight="bold", pad=14)
ax.set_xlabel("Estimated Pool Utilization Rate (%)", fontsize=11)
ax.set_ylabel("Average Monthly Variable Borrow APR (%)", fontsize=11)
ax.xaxis.set_major_formatter(mticker.PercentFormatter())
ax.yaxis.set_major_formatter(mticker.PercentFormatter())
ax.legend(title="Reserve Asset", frameon=True)
plt.tight_layout()
plt.savefig("images/03_utilization_vs_borrow_apr.png")
plt.close()

print("\nCharts successfully saved to images/!")
