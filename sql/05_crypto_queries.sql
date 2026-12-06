-- Run after ticks are inserted
CALL refresh_continuous_aggregate('crypto_ticks_1m', NULL, NULL);
SELECT * FROM crypto_ticks_1m ORDER BY bucket DESC, symbol LIMIT 30;
SELECT symbol, count(*) AS ticks, min(time) AS first_tick, max(time) AS last_tick FROM crypto_ticks GROUP BY symbol ORDER BY symbol;
