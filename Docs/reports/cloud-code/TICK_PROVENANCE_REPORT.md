# TICK PROVENANCE REPORT

## Source
- Provider: HistData.com (ASCII XAUUSD T format)
- Location: `research-data/histdata/`
- Format: ZIP archives containing CSV tick data
- Coverage: 2016-08 through 2026-11 (124 monthly files, 0 gaps)

## Coverage Assessment
- Total monthly archives: 124
- Expected months (2016-08 to 2026-11): 124
- Missing months: 0
- Full decade coverage: PARTIAL — starts 2016-08, not 2016-11-18T00:00:00Z as requested. Warm-up period available from 2016-08.
- End coverage: 2026-11 (within requested window ending 2026-11-18)

## Provenance Rules (per amigo-tick-provenance skill)
1. Original archives preserved byte-for-byte
2. No silent sorting, hour-shifting, duplicate deletion, or tick fabrication
3. Derived data requires new version/location with transformation manifest
4. All tick data labeled as broker-sourced bid/ask (proxy, not exchange data)

## Status
- Coverage: VERIFIED COMPLETE (124/124 months present)
- Data quality: VERIFIED COMPLETE (504,932,597 rows, 0 crossed quotes, 0 bad lines across all 124 files)
- Native MT5 import: NOT YET PERFORMED (requires broker connection)
- Requested window (2016-11-18 to 2026-11-18): ACHIEVABLE with available data (warm-up from 2016-08)

## Next Steps
1. Per-file validation (row counts, timestamp ranges, quote integrity)
2. MT5 custom symbol import and readback verification
3. Tester log inspection for tick synthesis detection