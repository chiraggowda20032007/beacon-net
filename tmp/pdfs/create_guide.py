from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.pdfbase.pdfmetrics import stringWidth
from reportlab.platypus import Paragraph
from reportlab.lib.enums import TA_LEFT
from reportlab.pdfgen import canvas
from pathlib import Path

OUT = Path('output/pdf/round-2-prototype-simple-guide.pdf')
OUT.parent.mkdir(parents=True, exist_ok=True)
W, H = A4
PURPLE = colors.HexColor('#7138E8')
DARK = colors.HexColor('#24134F')
INK = colors.HexColor('#25233A')
MUTED = colors.HexColor('#68657A')
PALE = colors.HexColor('#F5F1FF')
BORDER = colors.HexColor('#E8E1F7')
WHITE = colors.white

items = [
    ('Working progress', 'Show what your team has completed so far. A working demo is stronger than ideas alone.'),
    ('Technical build', 'Show that the main features work. Explain the tools or technology you used in simple words.'),
    ('Design and ease of use', 'Make the prototype clear and easy to use. Show how a person moves through it.'),
    ('Acting on Round 1 feedback', 'Explain what feedback you received and what you changed because of it.'),
    ('Teamwork and plan to finish', 'Show how everyone helped. Explain the next tasks and how you will finish the project.'),
]

c = canvas.Canvas(str(OUT), pagesize=A4)
c.setTitle('Round 2: Prototype - Simple Score Guide')
c.setAuthor('Beacon-NET Team')
# Background and header
c.setFillColor(colors.HexColor('#FBFAFF'))
c.rect(0, 0, W, H, fill=1, stroke=0)
c.setFillColor(DARK)
c.roundRect(32, H-142, W-64, 110, 18, fill=1, stroke=0)
c.setFillColor(colors.HexColor('#A98AFF'))
c.circle(W-78, H-86, 28, fill=1, stroke=0)
c.setFillColor(WHITE)
c.setFont('Helvetica-Bold', 18)
c.drawCentredString(W-78, H-92, '</>')
c.setFillColor(WHITE)
c.setFont('Helvetica-Bold', 25)
c.drawString(54, H-80, 'Round 2: Prototype')
c.setFillColor(colors.HexColor('#E6DCFF'))
c.setFont('Helvetica', 13)
c.drawString(55, H-105, 'A simple guide to the 50-mark evaluation')

# Intro
c.setFillColor(DARK)
c.setFont('Helvetica-Bold', 15)
c.drawString(42, H-176, 'Five areas are scored')
c.setFillColor(MUTED)
c.setFont('Helvetica', 10.5)
c.drawString(42, H-195, 'Each area is worth 10 marks. Together, they make 50 marks.')

style = ParagraphStyle('body', fontName='Helvetica', fontSize=10.5, leading=14, textColor=INK, alignment=TA_LEFT)
left = 42
card_w = W - 84
card_h = 78
gap = 10
top = H - 214
for i, (title, desc) in enumerate(items):
    y = top - (i+1)*card_h - i*gap
    c.setFillColor(WHITE)
    c.setStrokeColor(BORDER)
    c.setLineWidth(0.8)
    c.roundRect(left, y, card_w, card_h, 12, fill=1, stroke=1)
    c.setFillColor(PALE)
    c.circle(left+25, y+card_h/2, 14, fill=1, stroke=0)
    c.setFillColor(PURPLE)
    c.setFont('Helvetica-Bold', 9)
    c.drawCentredString(left+25, y+card_h/2-3, f'{i+1}')
    c.setFillColor(DARK)
    c.setFont('Helvetica-Bold', 13)
    c.drawString(left+50, y+card_h-25, title)
    c.setFillColor(PURPLE)
    c.roundRect(left+card_w-75, y+card_h-32, 58, 23, 11, fill=1, stroke=0)
    c.setFillColor(WHITE)
    c.setFont('Helvetica-Bold', 11)
    c.drawCentredString(left+card_w-46, y+card_h-24, '10 pts')
    p = Paragraph(desc, style)
    p.wrapOn(c, card_w-68, 34)
    p.drawOn(c, left+50, y+10)

# Preparation box
box_y = 48
box_h = 105
c.setFillColor(colors.HexColor('#EEE8FF'))
c.roundRect(42, box_y, card_w, box_h, 13, fill=1, stroke=0)
c.setFillColor(DARK)
c.setFont('Helvetica-Bold', 14)
c.drawString(58, box_y+box_h-25, 'Simple preparation checklist')
checklist = [
    'Be ready to show the prototype working.',
    'Describe one change made from Round 1 feedback.',
    'Say who is doing each remaining task and when it will be done.',
]
c.setFillColor(PURPLE)
c.setFont('Helvetica-Bold', 11)
c.setFillColor(INK)
c.setFont('Helvetica', 10.5)
for idx, text in enumerate(checklist):
    yy = box_y+box_h-48-idx*18
    c.setFillColor(PURPLE)
    c.circle(62, yy+3, 3, fill=1, stroke=0)
    c.setFillColor(INK)
    c.drawString(72, yy, text)

c.setFillColor(MUTED)
c.setFont('Helvetica', 8.5)
c.drawCentredString(W/2, 27, 'Round 2 Prototype | 5 categories x 10 marks = 50 marks')
c.save()
print(OUT.resolve())
