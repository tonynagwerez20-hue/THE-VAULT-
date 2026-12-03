# ACCOUNT SWEEP REPORT

## Method
Python risk_controller evaluation across 10 account sizes with approved piecewise risk curve.

## Results
| Balance (USD) | Risk % | Trade Allowed | Reason |
|---------------|--------|---------------|--------|
| 5 | 1.50 | NO | MIN_LOT_UNSAFE |
| 10 | 1.50 | NO | MIN_LOT_UNSAFE |
| 25 | 1.41 | NO | MIN_LOT_UNSAFE |
| 50 | 1.25 | YES | RISK_OK |
| 100 | 1.00 | YES | RISK_OK |
| 250 | 0.75 | YES | RISK_OK |
| 500 | 0.50 | YES | RISK_OK |
| 1000 | 0.50 | YES | RISK_OK |
| 5000 | 0.50 | YES | RISK_OK |
| 10000 | 0.50 | YES | RISK_OK |

## Interpretation
- USD 5, 10, 25: Correctly blocked (minimum lot size infeasible at 2% risk cap)
- USD 50+: Correctly allowed with decreasing risk percentage per approved curve
- No drawdown throttle applied (per Q03 verification)
- Daily hard stop 2% preserved
- MVE: First feasible equity with D=5, L_min=10 is ~276.39 (per Q04)

## Status
- Python verification: COMPLETE
- Native MQL5 tester verification: BLOCKED (no broker connection available)
- Cost/account assumptions: Labeled as assumptions (no historical broker data available)