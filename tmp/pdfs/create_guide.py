from pathlib import Path
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.enums import TA_LEFT
from reportlab.platypus import Paragraph
from reportlab.pdfgen import canvas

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

c = canvas.Canvas(str(OUT), pagesize=A4)
c.setTitle('Beacon-NET - Round 2 Prototype Guide')
c.setAuthor('Beacon-NET Team')
body = ParagraphStyle('body', fontName='Helvetica', fontSize=9.5, leading=13, textColor=INK, alignment=TA_LEFT)
small = ParagraphStyle('small', fontName='Helvetica', fontSize=9, leading=12, textColor=INK)

def page_header(title, subtitle, page_no):
    c.setFillColor(colors.HexColor('#FBFAFF'))
    c.rect(0, 0, W, H, fill=1, stroke=0)
    c.setFillColor(DARK)
    c.roundRect(32, H-116, W-64, 84, 16, fill=1, stroke=0)
    c.setFillColor(WHITE)
    c.setFont('Helvetica-Bold', 22)
    c.drawString(52, H-70, title)
    c.setFillColor(colors.HexColor('#E6DCFF'))
    c.setFont('Helvetica', 11)
    c.drawString(53, H-93, subtitle)
    c.setFillColor(MUTED)
    c.setFont('Helvetica', 8)
    c.drawRightString(W-38, 23, f'Beacon-NET | {page_no}')

def draw_paragraph(text, x, y_top, width, style=body):
    p = Paragraph(text, style)
    _, h = p.wrap(width, 200)
    p.drawOn(c, x, y_top-h)
    return h

# Page 1: Rubric translated to Beacon-NET
page_header('Beacon-NET: Round 2 Prototype', 'Simple explanation of the five judging areas (50 marks total)', 1)
intro = ('Beacon-NET is an emergency SOS app. Nearby Android phones can pass SOS messages between each other. '
         'When a phone with internet receives the request, the app can upload it to Firebase/Firestore for the dashboard.')
draw_paragraph(intro, 42, H-137, W-84, body)

criteria = [
    ('Working progress', '10 marks',
     'Show the app running on Android phones. Start the mesh, show the peer count, and send a sample SOS. '
     'If demonstrating offline mode, show the SOS waiting in the local queue.'),
    ('Technical build', '10 marks',
     'Explain simply: Nearby Connections links phones; the app relays SOS messages and saves them locally when offline; '
     'Firebase/Firestore stores requests for the dashboard when an app phone has internet.'),
    ('Design and ease of use', '10 marks',
     'Point out the clear steps: start the mesh, check connected peers, send a sample SOS, and see its latest status. '
     'Show the Firestore test screen only if it helps the audience.'),
    ('Acting on Round 1 feedback', '10 marks',
     'Tell the judges the real feedback your team received, then show the change made in Beacon-NET. '
     'If something is still unfinished, say what remains instead of claiming it is done.'),
    ('Teamwork and plan to finish', '10 marks',
     'Let each member explain one part they worked on or tested. Name the remaining tasks, who owns each one, and when it will be finished.'),
]
left, width, card_h, gap = 42, W-84, 91, 9
top = H-180
for i, (title, marks, desc) in enumerate(criteria):
    y = top - (i+1)*card_h - i*gap
    c.setFillColor(WHITE)
    c.setStrokeColor(BORDER)
    c.setLineWidth(0.8)
    c.roundRect(left, y, width, card_h, 11, fill=1, stroke=1)
    c.setFillColor(PALE)
    c.circle(left+24, y+card_h/2, 14, fill=1, stroke=0)
    c.setFillColor(PURPLE)
    c.setFont('Helvetica-Bold', 9)
    c.drawCentredString(left+24, y+card_h/2-3, str(i+1))
    c.setFillColor(DARK)
    c.setFont('Helvetica-Bold', 11.5)
    c.drawString(left+47, y+card_h-23, title)
    c.setFillColor(PURPLE)
    c.roundRect(left+width-75, y+card_h-30, 58, 21, 10, fill=1, stroke=0)
    c.setFillColor(WHITE)
    c.setFont('Helvetica-Bold', 9)
    c.drawCentredString(left+width-46, y+card_h-23, marks)
    draw_paragraph(desc, left+47, y+card_h-36, width-68, body)

c.setFillColor(MUTED)
c.setFont('Helvetica', 8.5)
c.drawCentredString(W/2, 23, 'Five categories x 10 marks each = 50 marks')
c.showPage()

# Page 2: Practical demonstration plan and accurate limits
page_header('A simple Beacon-NET demo plan', 'A short sequence that shows the project clearly', 2)
steps = [
    ('1. Prepare the phones', 'Open Beacon-NET on the Android phones. Allow Nearby devices permissions. Choose one phone that has working internet to act as the upload gateway.'),
    ('2. Start the mesh', 'Tap “Start mesh gateway” on each phone. Wait until the peer count shows a connection.'),
    ('3. Send an SOS', 'Tap “Send sample SOS” and show the receiving phone’s latest SOS status. These are test details and fixed demo coordinates, not a real patient or live GPS location.'),
    ('4. Show offline forwarding (if time allows)', 'Keep one phone without internet and create a sample SOS. Then connect it to a phone that has internet and Beacon-NET running. Show the saved SOS being passed to that phone and look for the request in Firestore.'),
]
left, width = 42, W-84
y_top = H-145
for i, (title, desc) in enumerate(steps):
    h = 116 if i == 3 else 92
    y = y_top-h
    c.setFillColor(WHITE)
    c.setStrokeColor(BORDER)
    c.setLineWidth(0.8)
    c.roundRect(left, y, width, h, 12, fill=1, stroke=1)
    c.setFillColor(DARK)
    c.setFont('Helvetica-Bold', 12)
    c.drawString(left+18, y+h-25, title)
    draw_paragraph(desc, left+18, y+h-39, width-36, body)
    y_top = y-12

# Important simple note
note_y = 67
note_h = 102
c.setFillColor(PALE)
c.roundRect(left, note_y, width, note_h, 12, fill=1, stroke=0)
c.setFillColor(DARK)
c.setFont('Helvetica-Bold', 12)
c.drawString(left+18, note_y+note_h-25, 'One important point')
note = ('A mesh connection sends Beacon-NET messages between phones; it does not share the other phone’s internet connection. '
        'For a dashboard upload, at least one phone running Beacon-NET must itself have internet access. Use sample data for the demo.')
draw_paragraph(note, left+18, note_y+note_h-39, width-36, body)

c.setFillColor(MUTED)
c.setFont('Helvetica', 8.5)
c.drawCentredString(W/2, 40, 'Keep the explanation simple: show what works, explain what changed, and be clear about what is still being improved.')
c.save()
print(OUT.resolve())
