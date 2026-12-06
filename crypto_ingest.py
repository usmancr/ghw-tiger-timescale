#!/usr/bin/env python3
"""Poll Coinbase public spot prices into a TimescaleDB/Tiger Cloud hypertable.

  TIGER_DB_URL=postgres://... python crypto_ingest.py --minutes 10
  python crypto_ingest.py --csv ticks.csv --minutes 10     # no DB needed
"""
import argparse, csv, os, sys, time, datetime as dt
import requests

SYMBOLS = ["BTC", "ETH", "SOL"]
URL = "https://api.coinbase.com/v2/prices/{}-USD/spot"

def fetch(sym):
    r = requests.get(URL.format(sym), timeout=10)
    r.raise_for_status()
    return r.json()["data"]["amount"]

def setup(conn):
    here = os.path.dirname(os.path.abspath(__file__))
    for p in (os.path.join(here, "sql", "03_crypto.sql"), os.path.join(here, "03_crypto.sql")):
        if os.path.exists(p):
            sql = open(p).read(); break
    else:
        sys.exit("03_crypto.sql not found")
    conn.autocommit = True  # continuous aggregates can't be created inside a transaction
    cur = conn.cursor()
    lines = [l for l in sql.splitlines() if not l.strip().startswith("--")]
    for stmt in "\n".join(lines).split(";"):
        if stmt.strip():
            cur.execute(stmt)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--interval", type=float, default=5.0, help="seconds between polls")
    ap.add_argument("--minutes", type=float, default=10.0, help="run time (0 = forever)")
    ap.add_argument("--csv", help="write ticks to this CSV instead of the database")
    a = ap.parse_args()

    conn = None; writer = None; f = None
    if a.csv:
        f = open(a.csv, "w", newline=""); writer = csv.writer(f); writer.writerow(["time", "symbol", "price"])
    else:
        import psycopg2
        url = os.environ.get("TIGER_DB_URL") or sys.exit("set TIGER_DB_URL")
        conn = psycopg2.connect(url, connect_timeout=15)
        setup(conn)

    end = time.time() + a.minutes * 60 if a.minutes else float("inf")
    n = 0
    while time.time() < end:
        t0 = time.time()
        for s in SYMBOLS:
            try:
                price = fetch(s)
            except Exception as e:
                print("fetch error", s, e, file=sys.stderr); continue
            ts = dt.datetime.now(dt.timezone.utc).isoformat()
            if writer:
                writer.writerow([ts, s, price]); f.flush()
            else:
                conn.cursor().execute("INSERT INTO crypto_ticks(time,symbol,price) VALUES (%s,%s,%s)", (ts, s, price))
            n += 1
        print(f"{dt.datetime.now():%H:%M:%S} ticks={n}", flush=True)
        time.sleep(max(0, a.interval - (time.time() - t0)))
    if conn:
        conn.cursor().execute("CALL refresh_continuous_aggregate('crypto_ticks_1m', NULL, NULL)")
    print("done", n)

if __name__ == "__main__":
    main()
