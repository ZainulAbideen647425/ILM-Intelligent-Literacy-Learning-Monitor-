"""F5 end-to-end: admin journeys in a real browser, WCAG 2.2 AA checks with axe-core.

Run: pytest e2e --browser chromium --browser firefox
"""

import time

import pytest
from axe_playwright_python.sync_playwright import Axe

pytestmark = pytest.mark.e2e

AXE_OPTIONS = {"runOnly": {"type": "tag", "values": ["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"]}}
PAGES = ["/", "/referrals/", "/classes/", "/teachers/"]


def assert_no_axe_violations(page):
    results = Axe().run(page, options=AXE_OPTIONS)
    assert results.violations_count == 0, results.generate_report()


def test_f5_e2e_01_admin_journey_next_step_to_pdf(signed_in, live_server):
    page = signed_in
    assert page.get_by_role("heading", name="Overview").is_visible()
    assert page.get_by_test_id("next-step").count() > 0

    page.get_by_role("link", name="See all referrals").click()
    page.wait_for_url(f"{live_server.url}/referrals/")
    with page.expect_download() as download_info:
        page.get_by_role("link", name="Referral list (PDF)").click()
    download = download_info.value
    assert download.suggested_filename == "ilm-referral-list.pdf"


def test_f5_e2e_02_change_a_referral_status(signed_in, live_server):
    page = signed_in
    page.goto(f"{live_server.url}/referrals/")
    first_select = page.locator("tbody select").first
    first_select.select_option("closed")
    page.locator("tbody .status-form button").first.click()
    page.wait_for_url(f"{live_server.url}/referrals/")
    assert page.locator("tbody select").first.input_value() == "closed"


@pytest.mark.parametrize("path", PAGES)
def test_f5_e2e_03_pages_meet_wcag_22_aa(signed_in, live_server, path):
    page = signed_in
    page.goto(f"{live_server.url}{path}")
    assert_no_axe_violations(page)


def test_f5_e2e_04_sign_in_page_meets_wcag_22_aa(page, live_server, transactional_db):
    page.goto(f"{live_server.url}/login/")
    assert_no_axe_violations(page)


def test_f5_e2e_05_keyboard_only(signed_in):
    page = signed_in
    page.keyboard.press("Tab")
    skip = page.get_by_role("link", name="Skip to main content")
    assert skip.evaluate("el => el === document.activeElement")
    page.keyboard.press("Enter")
    # The main-content controls are reachable in order and show a visible focus ring.
    for name in ("Referral list (PDF)", "See all referrals"):
        page.keyboard.press("Tab")
        focused = page.evaluate("document.activeElement.textContent.trim()")
        assert focused == name
        outline = page.evaluate("getComputedStyle(document.activeElement).outlineStyle")
        assert outline != "none"


def test_f5_e2e_06_overview_loads_in_under_two_seconds(signed_in, live_server):
    page = signed_in
    start = time.perf_counter()
    page.goto(f"{live_server.url}/", wait_until="load")
    assert time.perf_counter() - start < 2.0


@pytest.mark.parametrize("width", [1366, 768])
def test_f5_e2e_07_layout_fits_laptop_and_tablet(signed_in, live_server, width):
    page = signed_in
    page.set_viewport_size({"width": width, "height": 900})
    page.goto(f"{live_server.url}/")
    overflow = page.evaluate("document.documentElement.scrollWidth - document.documentElement.clientWidth")
    assert overflow <= 0, f"horizontal overflow of {overflow}px at {width}px"


def test_f7_e2e_01_notify_parent_page_meets_wcag_22_aa(signed_in, live_server):
    page = signed_in
    page.goto(f"{live_server.url}/referrals/")
    page.locator("[data-testid^=notify-]").first.click()
    page.wait_for_url("**/notify/")
    assert page.get_by_role("heading", name="Notify parent").is_visible()
    assert_no_axe_violations(page)
    # Without consent nothing is sent and the error is announced.
    page.get_by_role("button", name="Send on WhatsApp").click()
    assert page.get_by_role("alert").is_visible()
    assert_no_axe_violations(page)


SETUP_PAGES = ["/teachers/", "/teachers/add/", "/classes/", "/classes/add/", "/children/", "/children/add/"]


@pytest.mark.parametrize("path", SETUP_PAGES)
def test_setup_e2e_01_school_setup_pages_meet_wcag_22_aa(signed_in_real, live_server, path):
    page = signed_in_real
    page.goto(f"{live_server.url}{path}")
    assert_no_axe_violations(page)


def test_setup_e2e_02_add_children_by_pasting_a_list(signed_in_real, live_server):
    page = signed_in_real
    page.goto(f"{live_server.url}/children/add/")
    page.get_by_label("Class", exact=True).select_option(label="Class 3-B")
    page.get_by_label("Children's names, one per line").fill("Areeba Khan\nTaha Javed")
    page.get_by_role("button", name="Add children").click()
    assert page.get_by_text("Added 2 children to Class 3-B.").is_visible()
    assert page.get_by_role("row", name="Taha Javed").is_visible()
    assert_no_axe_violations(page)


def test_f5_e2e_login_show_password_and_error(page, live_server, transactional_db):
    page.goto(f"{live_server.url}/login/")
    password = page.get_by_label("Password")
    password.fill("not-the-password")
    toggle = page.get_by_role("button", name="Show")
    toggle.click()
    assert password.get_attribute("type") == "text"
    assert page.get_by_role("button", name="Hide").get_attribute("aria-pressed") == "true"
    page.get_by_label("School email").fill("nobody@school.pk")
    page.get_by_role("button", name="Sign in").click()
    assert page.get_by_role("alert").is_visible()
    # The email is kept so the teacher only retypes the password.
    assert page.get_by_label("School email").input_value() == "nobody@school.pk"
    assert_no_axe_violations(page)
