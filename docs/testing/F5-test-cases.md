# F5 — Test Case Specification (Admin web dashboard)

| ID | Requirement / characteristic (ISO/IEC 25010) | Technique | Automated in |
| --- | --- | --- | --- |
| F5-TC-01 | Signed-out users are sent to sign in (security) | Equivalence partitioning, 4 pages | `backend/tests/test_dashboard.py` |
| F5-TC-02 | Teachers get 403 on every admin page and the PDF (RBAC) | Equivalence partitioning | `backend/tests/test_dashboard.py` |
| F5-TC-03 | Administrators see every page; sample-data badge shown | Use case | `backend/tests/test_dashboard.py` |
| F5-TC-04 | Overview tiles match the data (follow up, screened of total, getting help) | Calculation check | `backend/tests/test_dashboard.py` |
| F5-TC-05 | Grade bars cover every child; segments add to 100% | Calculation check | `backend/tests/test_dashboard.py` |
| F5-TC-06 | Next-step cards show only children who need one, longest waiting first | Decision table | `backend/tests/test_dashboard.py` |
| F5-TC-07 | Changing a referral status is remembered | State transition | `backend/tests/test_dashboard.py` |
| F5-TC-08 | Unknown child or status rejected (400) | Invalid partitions | `backend/tests/test_dashboard.py` |
| F5-TC-09 | Status change requires a CSRF token (security) | Negative test | `backend/tests/test_dashboard.py` |
| F5-TC-10 | Referral PDF downloads, not cached | Use case | `backend/tests/test_dashboard.py` |
| F5-TC-11 | PDF lists only the selected children and carries the screening disclaimer (safety) | Use case | `backend/tests/test_dashboard.py` |
| F5-TC-12 | Security headers: X-Frame-Options DENY, nosniff, same-origin referrer | Inspection | `backend/tests/test_dashboard.py` |
| F5-TC-13 | No "dyslexic"/"weak" labels in templates or data code (safety) | Keyword scan | `backend/tests/test_dashboard.py` |
| F5-TC-14 | Overview renders in < 2 s for 1,000 children (performance efficiency) | Load test | `backend/tests/test_dashboard.py` |
| F5-E2E-01 | Admin journey: overview → referrals → PDF download | End-to-end, Chromium + Firefox | `backend/e2e/test_dashboard_e2e.py` |
| F5-E2E-02 | Change a referral status in the browser | End-to-end | `backend/e2e/test_dashboard_e2e.py` |
| F5-E2E-03/04 | Every page and sign-in: **zero axe-core violations** for WCAG 2.0/2.1/2.2 A and AA (ISO/IEC 40500:2025) | Automated accessibility | `backend/e2e/test_dashboard_e2e.py` |
| F5-E2E-05 | Keyboard only: skip link first, controls in order, visible focus ring | Accessibility | `backend/e2e/test_dashboard_e2e.py` |
| F5-E2E-06 | Overview loads in < 2 s in a real browser | Performance | `backend/e2e/test_dashboard_e2e.py` |
| F5-E2E-07 | No horizontal overflow at 1366 px (laptop) and 768 px (tablet) (compatibility) | Responsive check | `backend/e2e/test_dashboard_e2e.py` |

Also in CI: `ruff` lint/format, `manage.py check --deploy` with production settings, no missing migrations.

Manual at the gate: NVDA screen-reader spot check on Overview and Referrals; Design Review 4 with at least one school administrator.
