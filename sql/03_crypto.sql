-- Challenge: Real-time financial ingest (schema + 1-minute continuous aggregate)
CREATE EXTENSION IF NOT EXISTS timescaledb;

CREATE TABLE IF NOT EXISTS crypto_ticks (
  time   timestamptz NOT NULL,
  symbol text        NOT NULL,
  price  numeric     NOT NULL
);
SELECT create_hypertable('crypto_ticks', 'time', if_not_exists => TRUE);
CREATE INDEX IF NOT EXISTS crypto_ticks_symbol_time_idx ON crypto_ticks (symbol, time DESC);

CREATE MATERIALIZED VIEW IF NOT EXISTS crypto_ticks_1m
WITH (timescaledb.continuous) AS
SELECT time_bucket('1 minute', time) AS bucket,
       symbol,
       first(price, time) AS open,
       max(price)         AS high,
       min(price)         AS low,
       last(price, time)  AS close,
       avg(price)         AS avg_price,
       count(*)           AS ticks
FROM crypto_ticks
GROUP BY bucket, symbol
WITH NO DATA;

SELECT add_continuous_aggregate_policy('crypto_ticks_1m',
  start_offset      => INTERVAL '1 hour',
  end_offset        => INTERVAL '1 minute',
  schedule_interval => INTERVAL '1 minute',
  if_not_exists     => TRUE);
