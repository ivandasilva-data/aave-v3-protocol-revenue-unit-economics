WITH core_reserves AS (
    SELECT 
        reserve,
        symbol
    FROM (
        VALUES 
            (0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48, 'USDC'),
            (0xdac17f958d2ee523a2206206994597c13d831ec7, 'USDT'),
            (0xc02aaa39b223fe8d0a0e5c4f27ead9083c756cc2, 'WETH'),
            (0x2260fac5e5542a773aa44fbcfedf7c193bc2c599, 'WBTC'),
            (0x7f39c581f595b53c5cb19bd0b3f8da6c935e2ca0, 'wstETH')
    ) AS t(reserve, symbol)
),
monthly_rates AS (
    SELECT 
        date_trunc('month', r.evt_block_time) AS month,
        c.symbol,
        COUNT(*) AS rate_updates,
        AVG(CAST(r.variableBorrowRate AS DOUBLE) / 1e25) AS avg_borrow_apr_pct,
        AVG(CAST(r.liquidityRate AS DOUBLE) / 1e25) AS avg_supply_apr_pct,
        MAX(CAST(r.variableBorrowIndex AS DOUBLE) / 1e27) AS end_borrow_index,
        MAX(CAST(r.liquidityIndex AS DOUBLE) / 1e27) AS end_liquidity_index
    FROM aave_v3_ethereum.Pool_evt_ReserveDataUpdated r
    INNER JOIN core_reserves c 
        ON r.reserve = c.reserve
    WHERE r.evt_block_time >= TIMESTAMP '2023-02-01'
      AND r.evt_block_time < date_trunc('month', NOW())
    GROUP BY 1, 2
)
SELECT 
    month,
    symbol,
    rate_updates,
    ROUND(avg_borrow_apr_pct, 2) AS avg_borrow_apr_pct,
    ROUND(avg_supply_apr_pct, 2) AS avg_supply_apr_pct,
    ROUND(avg_borrow_apr_pct - avg_supply_apr_pct, 2) AS net_rate_spread_pct,
    ROUND(end_borrow_index, 4) AS end_borrow_index,
    ROUND(end_liquidity_index, 4) AS end_liquidity_index
FROM monthly_rates
ORDER BY month ASC, symbol ASC
