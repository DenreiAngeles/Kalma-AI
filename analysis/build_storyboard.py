"""Build the course storyboard from the checked-in analysis charts.

The text figures are taken from README_DS.md. After rerunning the notebooks,
update the figures and interpretations here if the results change.
"""

from pathlib import Path

from PIL import Image
from reportlab.lib.colors import HexColor, white
from reportlab.lib.enums import TA_LEFT
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.utils import ImageReader
from reportlab.pdfgen.canvas import Canvas
from reportlab.platypus import Paragraph


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "docs" / "kalma-ds-storyboard.pdf"
WIDTH, HEIGHT = 1008, 567
INK = HexColor("#153332")
MUTED = HexColor("#425C59")
ACCENT = HexColor("#08766A")
PAPER = HexColor("#F3F7F4")
RULE = HexColor("#D1DED7")


def paragraph(canvas, value, x, top, width, size, color=INK, bold=False):
    style = ParagraphStyle(
        "storyboard", fontName="Helvetica-Bold" if bold else "Helvetica",
        fontSize=size, leading=size * 1.28, textColor=color, alignment=TA_LEFT,
    )
    item = Paragraph(value, style)
    _, height = item.wrap(width, HEIGHT)
    item.drawOn(canvas, x, top - height)
    return top - height


def frame(canvas, page, label, title, source):
    canvas.setFillColor(PAPER)
    canvas.rect(0, 0, WIDTH, HEIGHT, fill=1, stroke=0)
    paragraph(canvas, label.upper(), 48, 529, 900, 12, ACCENT, True)
    paragraph(canvas, title, 48, 503, 912, 35, bold=True)
    canvas.setStrokeColor(RULE)
    canvas.line(48, 46, 960, 46)
    paragraph(canvas, source, 48, 35, 868, 10, MUTED)
    paragraph(canvas, str(page), 934, 35, 26, 10, MUTED, True)


def picture(canvas, path, x, y, width, height, *, top_fraction=None):
    if top_fraction is None:
        image = ImageReader(str(ROOT / path))
    else:
        with Image.open(ROOT / path) as original:
            right, bottom = original.size
            image = ImageReader(original.crop((0, 0, right, round(bottom * top_fraction))))
    image_width, image_height = image.getSize()
    scale = min(width / image_width, height / image_height)
    w, h = image_width * scale, image_height * scale
    canvas.drawImage(image, x + (width - w) / 2, y + (height - h) / 2,
                     w, h, mask="auto")


def chart_page(canvas, page, label, title, chart, number, headline, detail, source):
    frame(canvas, page, label, title, source)
    canvas.setFillColor(white)
    canvas.roundRect(48, 75, 636, 351, 13, fill=1, stroke=0)
    picture(canvas, f"analysis/charts/{chart}.png", 60, 87, 612, 327)
    paragraph(canvas, number, 710, 418, 250, 36, ACCENT, True)
    bottom = paragraph(canvas, headline, 710, 362, 250, 21, bold=True)
    paragraph(canvas, detail, 710, bottom - 15, 250, 15, MUTED)
    canvas.showPage()


def build():
    canvas = Canvas(str(OUTPUT), pagesize=(WIDTH, HEIGHT), pageCompression=1)
    canvas.setTitle("What 34,270 survey responses can teach Kalma")
    canvas.setAuthor("Kalma Data Science and AI project team")
    canvas.setFillColor(INK)
    canvas.rect(0, 0, WIDTH, HEIGHT, fill=1, stroke=0)
    paragraph(canvas, "FUNDAMENTALS OF DATA SCIENCE  /  PHILIPPINES", 56, 514, 860, 14,
              HexColor("#A8E4D7"), True)
    paragraph(canvas, "What 34,270 survey responses<br/>can teach Kalma", 56, 456, 895, 58,
              white, True)
    paragraph(canvas, "An exploratory analysis of depression, anxiety and stress survey responses, "
              "and what those findings suggest for an optional mobile check-in.",
              56, 271, 745, 22, HexColor("#D4E8E1"))
    paragraph(canvas, "Batangas State University, The National Engineering University – Alangilan",
              56, 188, 880, 17, white, True)
    paragraph(canvas, "Kalma Data Science + AI team  /  SDG 3 Good Health and Well-being",
              56, 151, 880, 16, HexColor("#A8E4D7"), True)
    paragraph(canvas, "Denrei Samuel M. Angeles  ·  Eon Maxell P. Busque<br/>"
              "Janison Giane A. Bustos  ·  Hubert Ross O. San Gil",
              56, 112, 880, 17, white)
    canvas.showPage()

    chart_page(
        canvas, 2, "Dataset and cleaning", "From 39,775 responses to 34,270",
        "01_cleaning_funnel", "34,270", "responses retained",
        "The public DASS-42 dataset covers 42 items across three scales. "
        "We excluded failed fake-word checks, implausible ages, unusually fast responses "
        "and identical answers across all items. The notebook downloads the source data.",
        "Source: Open Source Psychometrics Project (2019)  ·  Notebook 01",
    )
    chart_page(
        canvas, 3, "Sample profile", "Who took the online survey?",
        "02_who_responded", "63%", "of respondents were from ASEAN",
        "Most ASEAN responses came from Malaysia. About 73% of all respondents were 13–24 "
        "and 74% answered on a phone. The sample is relevant to a mobile wellness project "
        "and describes people who chose to take the survey.",
        "Source: DASS-42 responses, 2017–2019  ·  Notebook 01",
    )
    chart_page(
        canvas, 4, "Main finding", "Younger respondents reported more symptoms",
        "04_severity_by_age", "65% vs 26%", "severe-or-higher anxiety scores",
        "The share was about 65% at ages 13–17 and 26% at ages 35+. "
        "A similar age gradient appears for depression and stress. These are questionnaire "
        "severity bands among respondents, not estimates for everyone in those age groups.",
        "Source: DASS-42 responses  ·  Notebook 01  ·  Scoring: Lovibond & Lovibond (1995)",
    )
    chart_page(
        canvas, 5, "Group comparison", "The ASEAN anxiety gap persisted by age band",
        "22_region_within_age", "+6.2 pp", "pooled age-standardized anxiety gap",
        "ASEAN minus rest of world was +6.4 percentage points in each of the three younger "
        "bands and +4.3 at ages 35+. Standardizing puts both groups on the same age-band mix. "
        "Ages can still differ within each band.",
        "Source: DASS-42 responses  ·  Notebook 03  ·  pp = percentage points",
    )
    chart_page(
        canvas, 6, "Experiences", "Which experiences did young respondents report?",
        "08_most_common_experiences", "64%", "reported getting upset rather easily",
        "Among 16,450 ASEAN respondents aged 13–24, worry about panicking (59%) and "
        "feeling sad and depressed (57%) were also common. Percentages count answers of "
        "“a good part of the time” or more.",
        "Source: DASS-42 responses  ·  Notebook 01  ·  Young ASEAN respondents",
    )
    chart_page(
        canvas, 7, "Experiences", "Depression, anxiety and stress moved together",
        "07_correlation_heatmap", "0.66–0.80", "correlations between the three scales",
        "Respondents with higher scores on one scale tended to score higher on others. "
        "This helped motivate a check-in that reflects combinations of experiences. "
        "The heatmap also includes personality measures: emotional stability, "
        "extraversion and conscientiousness.",
        "Source: DASS-42 responses  ·  Notebook 01  ·  Pearson correlations",
    )

    frame(canvas, 8, "Application", "From survey evidence to the Kalma check-in",
          "Sources: Project notebooks listed on the references page  ·  Kalma app screenshot")
    items = [
        ("Ask about experiences", "The optional cards use concrete experiences from the survey. "
         "The AI notebook selected ten cards for the model."),
        ("Show how common a pattern was", "The result reports the proportion in our survey sample. "
         "Users can optionally compare with respondents in their age band."),
        ("Keep the result in perspective", "The check-in describes the past week and links to existing "
         "Kalma tools. The source survey was self-selected, predominantly Malaysian within ASEAN, "
         "and collected in 2017–2019."),
    ]
    top = 411
    for heading, description in items:
        top = paragraph(canvas, heading, 48, top, 582, 21, ACCENT, True)
        top = paragraph(canvas, description, 48, top - 5, 582, 16, MUTED) - 24
    picture(canvas, "docs/screenshots/ds_ai_result_feeling_low.png",
            658, 70, 302, 365, top_fraction=0.59)
    canvas.showPage()

    frame(canvas, 9, "References", "Sources and reproducibility",
          "Kalma Data Science + AI course project")
    references = [
        ("Dataset", "Open Source Psychometrics Project. (2019). "
         "<i>Answers to the Depression Anxiety Stress Scales.</i> "
         '<link href="https://openpsychometrics.org/_rawdata/" color="#08766A">Public dataset listing</link>.'),
        ("Scoring and interpretation", "Lovibond, S. H., &amp; Lovibond, P. F. (1995). "
         "<i>Manual for the Depression Anxiety Stress Scales</i> (2nd ed.). Psychology Foundation of Australia."),
        ("Analysis and app", "Kalma Data Science + AI project team. "
         "<i>01_dass_eda.ipynb</i> (cleaning and exploratory analysis), "
         "<i>03_group_comparisons.ipynb</i> (age-band comparisons), and "
         "<i>02_patterns_model.ipynb</i> (model development)."),
        ("Storyboard format", "ASEAN Foundation. "
         '<link href="https://aseandse.org/data-analytics-storyboard-requirement/" color="#08766A">'
         "ASEAN Data Science Explorers storyboard guidance</link>. Charts in this course adaptation "
         "come from the project’s Python notebooks."),
    ]
    top = 414
    for heading, description in references:
        top = paragraph(canvas, heading, 48, top, 912, 19, ACCENT, True)
        top = paragraph(canvas, description, 48, top - 4, 880, 16, MUTED) - 16
    canvas.save()


if __name__ == "__main__":
    build()
