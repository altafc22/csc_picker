"""Regenerates assets/flags.webp, one picture with the flags of all countries.

    pip install cairosvg pillow
    npm pack flag-icons && tar xzf flag-icons-*.tgz
    python3 tool/build_flags.py package/flags/4x3

Prints the ISO codes in order, for `_codes` in lib/src/country_flag.dart.
"""
import io
import json
import sys

import cairosvg
from PIL import Image

SIZE = (72, 54)
COLUMNS = 16

countries = json.load(open('assets/data/countries.json'))
codes = sorted(country['iso2'] for country in countries)
rows = -(-len(codes) // COLUMNS)
sheet = Image.new('RGB', (SIZE[0] * COLUMNS, SIZE[1] * rows), 'white')
for index, code in enumerate(codes):
    svg = '%s/%s.svg' % (sys.argv[1], code.lower())
    png = cairosvg.svg2png(url=svg, output_width=SIZE[0] * 3, output_height=SIZE[1] * 3)
    image = Image.open(io.BytesIO(png)).convert('RGBA').resize(SIZE, Image.LANCZOS)
    sheet.paste(image, (index % COLUMNS * SIZE[0], index // COLUMNS * SIZE[1]), image)
sheet.save('assets/flags.webp', quality=88, method=6)
print(''.join(codes))
