-- Challenge: Hypertable + IoT dataset (simulated sensors)
CREATE EXTENSION IF NOT EXISTS timescaledb;

DROP MATERIALIZED VIEW IF EXISTS sensor_hourly;
DROP TABLE IF EXISTS sensor_data;

CREATE TABLE sensor_data (
  time        timestamptz NOT NULL,
  sensor_id   int,
  temperature double precision,
  humidity    double precision,
  cpu         double precision
);

-- Turn the table into a hypertable partitioned by time
SELECT create_hypertable('sensor_data', 'time');

CREATE INDEX IF NOT EXISTS sensor_data_sensor_time_idx ON sensor_data (sensor_id, time DESC);

-- ~7 days of simulated readings, 10 sensors, one reading every 5 minutes
INSERT INTO sensor_data (time, sensor_id, temperature, humidity, cpu)
SELECT t,
       s,
       20 + 5*sin(extract(epoch FROM t)/86400*2*pi()) + s*0.3 + random()*2,
       50 + 10*cos(extract(epoch FROM t)/86400*2*pi()) + random()*5,
       10 + random()*80
FROM generate_series(now() - interval '7 days', now(), interval '5 minutes') AS t,
     generate_series(1, 10) AS s;

-- Query 1: total rows
SELECT count(*) AS total_rows FROM sensor_data;

-- Query 2: latest reading per sensor
SELECT DISTINCT ON (sensor_id) sensor_id, time, round(temperature::numeric,2) AS temperature,
       round(humidity::numeric,2) AS humidity, round(cpu::numeric,2) AS cpu
FROM sensor_data
ORDER BY sensor_id, time DESC;

-- Query 3: last 24h per-sensor stats
SELECT sensor_id, count(*) AS readings, round(avg(temperature)::numeric,2) AS avg_temp,
       round(max(temperature)::numeric,2) AS max_temp
FROM sensor_data
WHERE time > now() - interval '24 hours'
GROUP BY sensor_id ORDER BY sensor_id;

-- Query 4: confirm it is a hypertable
SELECT hypertable_name, num_chunks FROM timescaledb_information.hypertables WHERE hypertable_name = 'sensor_data';
