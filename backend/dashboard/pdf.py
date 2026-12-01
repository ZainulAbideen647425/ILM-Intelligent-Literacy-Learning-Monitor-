"""Referral list as a PDF (one click from the dashboard)."""

from __future__ import annotations

from io import BytesIO

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

AUBERGINE = colors.HexColor("#2B1838")
SAND = colors.HexColor("#F1E3C6")
CREAM = colors.HexColor("#FFF4DE")

DISCLAIMER = (
    "This list comes from a screening, not a diagnosis. Each child named here should be "
    "seen by a qualified specialist before any conclusion is drawn."
)


def referral_pdf(school, rows: list[dict], *, compress: bool = True) -> bytes:
    """Builds the referral list. `compress=False` keeps text searchable for tests."""
    buffer = BytesIO()
    doc = SimpleDocTemplate(
        buffer,
        pagesize=A4,
        leftMargin=18 * mm,
        rightMargin=18 * mm,
        topMargin=18 * mm,
        bottomMargin=18 * mm,
        title="ILM referral list",
        author="ILM",
        pageCompression=1 if compress else 0,
        invariant=1,
    )
    styles = getSampleStyleSheet()
    h1 = ParagraphStyle("h1", parent=styles["Heading1"], textColor=AUBERGINE, fontSize=18)
    body = ParagraphStyle("body", parent=styles["BodyText"], fontSize=10, leading=14)

    story = [
        Paragraph("Referral list", h1),
        Paragraph(f"{school.name} &middot; {school.today:%d %B %Y}", body),
        Spacer(1, 6 * mm),
    ]
    data = [["Child", "Class", "Status", "Since", "Note"]]
    for row in rows:
        data.append(
            [
                row["child"].name,
                row["class"].name,
                row["status_label"],
                f"{row['since']:%d %b %Y}",
                row["note"] or "",
            ]
        )
    if len(data) == 1:
        story.append(Paragraph("No children are on the referral list.", body))
    else:
        table = Table(data, colWidths=[45 * mm, 25 * mm, 40 * mm, 25 * mm, None], repeatRows=1)
        table.setStyle(
            TableStyle(
                [
                    ("BACKGROUND", (0, 0), (-1, 0), AUBERGINE),
                    ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
                    ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
                    ("FONTSIZE", (0, 0), (-1, -1), 10),
                    ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, CREAM]),
                    ("GRID", (0, 0), (-1, -1), 0.5, SAND),
                    ("VALIGN", (0, 0), (-1, -1), "TOP"),
                    ("TOPPADDING", (0, 0), (-1, -1), 4),
                    ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
                ]
            )
        )
        story.append(table)
    story += [Spacer(1, 8 * mm), Paragraph(DISCLAIMER, body)]
    doc.build(story)
    return buffer.getvalue()
