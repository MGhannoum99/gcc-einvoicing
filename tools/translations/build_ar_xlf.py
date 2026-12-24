"""Builds GCC E-Invoicing/Translations/GCC E-Invoicing.ar-SA.xlf from the generated
g.xlf (committed by the Translation source workflow) and the ar-SA.json glossary.

Usage: python3 tools/translations/build_ar_xlf.py
Sources without an Arabic text are listed; add them to ar-SA.json and run again.
Sources are kept XML-escaped exactly as they appear in the g.xlf.
"""
import json
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
here = Path(__file__).resolve().parent
source_xlf = here / 'GCC E-Invoicing.g.xlf'
glossary = json.loads((here / 'ar-SA.json').read_text(encoding='utf-8'))
target_xlf = root / 'GCC E-Invoicing' / 'Translations' / 'GCC E-Invoicing.ar-SA.xlf'

text = source_xlf.read_text(encoding='utf-8-sig').replace('target-language="en-US"', 'target-language="ar-SA"', 1)
missing = set()


def add_target(match):
    source = match.group(1)
    arabic = glossary.get(source)
    if arabic is None:
        missing.add(source)
        return match.group(0)
    if sorted(re.findall(r'%\d', source)) != sorted(re.findall(r'%\d', arabic)):
        sys.exit(f'Placeholder mismatch for: {source}')
    return f'<source>{source}</source>\n          <target state="translated">{arabic}</target>'


text = re.sub(r'<source>(.*?)</source>', add_target, text, flags=re.S)
target_xlf.parent.mkdir(parents=True, exist_ok=True)
target_xlf.write_text(text, encoding='utf-8')
print(f'Wrote {target_xlf.relative_to(root)}')
if missing:
    print(f'{len(missing)} source text(s) without Arabic:')
    for source in sorted(missing):
        print(f'  {source}')
    sys.exit(1)
