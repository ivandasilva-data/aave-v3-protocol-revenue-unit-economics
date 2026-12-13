WITH core_reserves AS (
    SELECT reserve, symbol, reserve_factor
    FROM (
        VALUES 
            (0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48, 'USDC', 0.10),
            (0xdac17f958d2ee523a2206206994597c13d831ec7, 'USDT', 0.10),
            (0xc02aaa39b223fe8d0a0e5c4f27ead9083c756cc2, 'WETH', 0.15),
            (0x2260fac5e5542a773aa44fbcfedf7c193bc2c599, 'WBTC', 0.20),
            (0x7f39c581f595b53c5cb19bd0b3f8da6c935e2ca0, 'wstETH', 0.15)
    ) AS t(reserve, symbol, reserve_factor)
),
monthly_supply AS (
    SELECT 
        date_trunc('month', block_time) AS month,
        token_address AS reserve,
        SUM(amount_usd) AS net_supply_flow_usd
    FROM lending.supply
    WHERE project = 'aave'
      AND version = '3'
      AND blockchain = 'ethereum'
      AND block_time >= TIMESTAMP '2023-02-01'
      AND block_time < date_trunc('month', NOW())
    GROUP BY 1, 2
),
monthly_borrow AS (
    SELECT 
        date_trunc('month', block_time) AS month,
        token_address AS reserve,
        SUM(CASE WHEN transaction_type = 'borrow' THEN amount_usd ELSE 0 END) AS gross_borrow_usd,
        SUM(amount_usd) AS net_borrow_flow_usd
    FROM lending.borrow
    WHERE project = 'aave'
      AND version = '3'
      AND blockchain = 'ethereum'
      AND block_time >= TIMESTAMP '2023-02-01'
      AND block_time < date_trunc('month', NOW())
    GROUP BY 1, 2
),
monthly_rates AS (
    SELECT 
        date_trunc('month', evt_block_time) AS month,
        reserve,
        AVG(CAST(variableBorrowRate AS DOUBLE) / 1e25) AS avg_borrow_apr_pct,
        AVG(CAST(liquidityRate AS DOUBLE) / 1e25) AS avg_supply_apr_pct
    FROM aave_v3_ethereum.Pool_evt_ReserveDataUpdated
    WHERE evt_block_time >= TIMESTAMP '2023-02-01'
      AND evt_block_time < date_trunc('month', NOW())
    GROUP BY 1, 2
),
combined AS (
    SELECT 
        r.month,
        c.symbol,
        c.reserve_factor,
        COALESCE(s.net_supply_flow_usd, 0) AS net_supply_flow_usd,
        COALESCE(b.gross_borrow_usd, 0) AS gross_borrow_usd,
        COALESCE(b.net_borrow_flow_usd, 0) AS net_borrow_flow_usd,
        SUM(COALESCE(s.net_supply_flow_usd, 0)) OVER (PARTITION BY c.symbol ORDER BY r.month) AS cumulative_net_supply_usd,
        SUM(COALESCE(b.net_borrow_flow_usd, 0)) OVER (PARTITION BY c.symbol ORDER BY r.month) AS cumulative_net_borrow_usd,
        r.avg_borrow_apr_pct,
        r.avg_supply_apr_pct
    FROM monthly_rates r
    INNER JOIN core_reserves c ON r.reserve = c.reserve
    LEFT JOIN monthly_supply s ON r.month = s.month AND r.reserve = s.reserve
    LEFT JOIN monthly_borrow b ON r.month = b.month AND r.reserve = b.reserve
)
SELECT 
    month,
    symbol,
    ROUND(gross_borrow_usd / 1e6, 2) AS gross_borrow_millions_usd,
    ROUND(GREATEST(cumulative_net_supply_usd, 0) / 1e6, 2) AS est_supply_tvl_millions_usd,
    ROUND(GREATEST(cumulative_net_borrow_usd, 0) / 1e6, 2) AS est_active_debt_millions_usd,
    ROUND(GREATEST(cumulative_net_borrow_usd, 0) * 100.0 / NULLIF(GREATEST(cumulative_net_supply_usd, 0), 0), 2) AS est_utilization_pct,
    ROUND(avg_borrow_apr_pct, 2) AS avg_borrow_apr_pct,
    ROUND(avg_supply_apr_pct, 2) AS avg_supply_apr_pct,
    ROUND((GREATEST(cumulative_net_borrow_usd, 0) * (avg_borrow_apr_pct / 100.0) / 12.0) / 1e6, 2) AS est_monthly_gross_fees_millions_usd,
    ROUND((GREATEST(cumulative_net_borrow_usd, 0) * (avg_borrow_apr_pct / 100.0) / 12.0 * reserve_factor) / 1e6, 2) AS est_monthly_protocol_rev_millions_usd
FROM combined
ORDER BY month ASC, symbol ASC
