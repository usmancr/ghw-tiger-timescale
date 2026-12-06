#!/usr/bin/env python3
"""Turn ticks CSV into 04_crypto_ticks_insert.sql (console-paste fallback)."""
import csv, sys
src = sys.argv[1] if len(sys.argv) > 1 else "ticks.csv"
dst = sys.argv[2] if len(sys.argv) > 2 else "sql/04_crypto_ticks_insert.sql"
rows = list(csv.DictReader(open(src)))
with open(dst, "w") as o:
    o.write("-- Real Coinbase spot ticks (BTC/ETH/SOL), collected by crypto_ingest.py --csv\n")
    o.write("INSERT INTO crypto_ticks(time,symbol,price) VALUES\n")
    o.write(",\n".join(f"('{r['time']}','{r['symbol']}',{r['price']})" for r in rows))
    o.write(";\nCALL refresh_continuous_aggregate('crypto_ticks_1m', NULL, NULL);\n")
print(len(rows), "rows ->", dst)
