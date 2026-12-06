# Tiger Data challenges – MLH Global Hack Week: Open Source

Three small projects on [Tiger Cloud](https://www.tigerdata.com/) (TimescaleDB). No credentials are stored here.

## 1. Hypertable + IoT dataset
`sql/01_hypertable_iot.sql` creates `sensor_data(time, sensor_id, temperature, humidity, cpu)`, converts it to a
hypertable with `create_hypertable`, and loads 7 days of simulated readings (10 sensors, every 5 minutes, via
`generate_series` + `random()`), then runs count / latest-per-sensor / 24h-stats queries.

## 2. Continuous aggregates
`sql/02_continuous_aggregate.sql` creates `sensor_hourly`, a `time_bucket('1 hour')` continuous aggregate (avg/max/min
temperature, avg humidity per sensor), adds a refresh policy, refreshes it and queries the newest buckets.

## 3. Real-time financial ingest
`crypto_ingest.py` polls Coinbase public spot prices (BTC, ETH, SOL) every ~5 s into the `crypto_ticks` hypertable.
`sql/03_crypto.sql` also defines `crypto_ticks_1m`, a 1-minute OHLC continuous aggregate with a refresh policy.

```bash
pip install -r requirements.txt
export TIGER_DB_URL='postgres://USER:PASSWORD@HOST:PORT/tsdb?sslmode=require'   # from your Tiger Cloud service
python crypto_ingest.py --minutes 10          # ingest into the DB
python crypto_ingest.py --csv ticks.csv --minutes 10    # or collect to CSV
python csv_to_sql.py ticks.csv sql/04_crypto_ticks_insert.sql   # CSV -> INSERT script for the console SQL editor
```
Run the SQL files with `psql "$TIGER_DB_URL" -f sql/01_hypertable_iot.sql` (then 02, 03, 05) or paste them into the
Tiger Cloud console SQL editor.

## 4. Tiger CLI + MCP

Installed [Tiger CLI](https://github.com/timescale/tiger-cli) v0.30.0 and authenticated to Tiger Cloud project `i4gimcfnbq` with client API keys (keys are not stored in this repo). Configured the Tiger MCP server for Cursor.

```bash
curl -fsSL https://cli.tigerdata.com | sh
export PATH="$HOME/.local/bin:$PATH"

# Load client credentials from a private local env file (not committed)
#   TIGER_PUBLIC_KEY, TIGER_SECRET_KEY, TIGER_PROJECT_ID
tiger auth login --public-key "$TIGER_PUBLIC_KEY" --secret-key "$TIGER_SECRET_KEY" --project-id "$TIGER_PROJECT_ID"
tiger auth status
tiger service list          # db-94614 / cxqg7ifspq, READY, us-east-1

tiger mcp install cursor    # writes ~/.cursor/mcp.json
tiger mcp list              # lists MCP tools, prompts, and resources
# ~/.cursor/mcp.json runs: tiger mcp start
```

Proof screenshot: [`screenshots/tiger-cli-mcp.png`](screenshots/tiger-cli-mcp.png)
