# F5 Gate Report — Admin web dashboard

**Phase:** F5 (Days 10–12) · **Branch:** `phase/f5-dashboard` · **Result:** ✅ Automated gate passed; manual checks pending

## Exit criteria

| Criterion | Evidence | Status |
| --- | --- | --- |
| Dashboard built to Direction B (tiles, grade bars, next-step cards, PDF) | Overview, Referrals, Classes, Teachers pages | ✅ |
| RBAC: teachers cannot read admin data through any route | F5-TC-01..02 (sign-in required; teachers 403 incl. PDF) | ✅ |
| WCAG 2.2 AA (ISO/IEC 40500:2025) | **0 axe-core violations** on every page and sign-in, Chromium + Firefox; keyboard-only + visible focus (F5-E2E-03..05) | ✅ |
| Overview < 2 s with 1,000 children | Server render < 2 s (F5-TC-14); browser load < 2 s (F5-E2E-06) | ✅ |
| PDF lists only selected children, with the screening disclaimer | F5-TC-10..11 | ✅ |
| Works on laptop (1366 px) and tablet (768 px) | No horizontal overflow (F5-E2E-07) | ✅ |
| Production security settings | `check --deploy --fail-level ERROR` passes; CSRF enforced (F5-TC-09); security headers (F5-TC-12) | ✅ |
| Design Review 4 with a school administrator; NVDA spot check | Needs people | ⏳ |

## Test results (CI)

| Suite | Result |
| --- | --- |
| Web unit + integration (pytest-django) | **26/26** |
| Web end-to-end + axe (Playwright, Chromium and Firefox) | **22/22** (11 tests × 2 browsers) |
| Lint (ruff), deploy check, migrations check | ✅ |
| Mobile (re-run, no changes) | **115/115** |

## Notes

- Django **6.1.3**, reportlab **5.1.3**, Python **3.13** in CI.
- Two deploy-check warnings remain by design: `SECURE_HSTS_INCLUDE_SUBDOMAINS` and `SECURE_HSTS_PRELOAD` are off because the school's domain is unknown. Turn them on once hosting is decided.
- Referral status changes are kept per browser session until the real backend stores them.
- The dashboard is English-first with Urdu class names; a full Urdu dashboard is in the backlog.
