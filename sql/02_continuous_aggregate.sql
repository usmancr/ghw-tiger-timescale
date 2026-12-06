-- Challenge: Continuous Aggregates (run after 01_hypertable_iot.sql)
DROP MATERIALIZED VIEW IF EXISTS sensor_hourly;

CREATE MATERIALIZED VIEW sensor_hourly
WITH (timescaledb.continuous) AS
SELECT time_bucket('1 hour', time) AS bucket,
       sensor_id,
       avg(temperature) AS avg_temp,
       max(temperature) AS max_temp,
       min(temperature) AS min_temp,
       avg(humidity)    AS avg_humidity
FROM sensor_data
GROUP BY bucket, sensor_id
WITH NO DATA;

SELECT add_continuous_aggregate_policy('sensor_hourly',
  start_offset      => INTERVAL '3 days',
  end_offset        => INTERVAL '1 hour',
  schedule_interval => INTERVAL '1 hour');

CALL refresh_continuous_aggregate('sensor_hourly', NULL, NULL);

SELECT bucket, sensor_id, round(avg_temp::numeric,2) AS avg_temp, round(max_temp::numeric,2) AS max_temp,
       round(min_temp::numeric,2) AS min_temp, round(avg_humidity::numeric,2) AS avg_humidity
FROM sensor_hourly
ORDER BY bucket DESC, sensor_id
LIMIT 20;

SELECT count(*) AS hourly_rows FROM sensor_hourly;
