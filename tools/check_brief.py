"""Read-only checks for the First Walk setup, run from any directory."""
from pathlib import Path
from zipfile import ZipFile
import re
import sys

root = Path(__file__).resolve().parents[1]
errors = []
brief = (root / 'docs/FIRST_WALK.md').read_text(encoding='utf-8')
clock = (root / 'game/environment/forest_clock.gd').read_text(encoding='utf-8')


def expect(value, message):
    if not value:
        errors.append(message)


docs = ['AGENTS.md', 'README.md', 'GAME_BRIEF.md', 'docs/FIRST_WALK.md', 'docs/VERIFY.md']
for item in docs + ['future/ROADMAP.md', 'archive/README.md']:
    path = root / item
    content = path.read_text(encoding='utf-8')
    for link in re.findall(r'\]\(([^)]+)\)', content):
        if '://' not in link:
            expect((path.parent / link.split('#')[0]).exists(), f'{item}: missing {link}')
    if item in docs:
        for pattern in [r'\b(?:12|120)[ -]minute\b', r'\b18:00\b', r'\bThree\.js\b',
                        r'original camp-to-sale loop', r'\b132 (?:wildlife|species|profiles)\b']:
            expect(not re.search(pattern, content, re.I), f'{item}: obsolete setting {pattern}')

for obsolete in ['Understory.txt', 'Project-Instructions.txt', 'Understory-First-Walk.zip',
                 'Understory-Wildlife.json']:
    expect(not (root / obsolete).exists(), f'Conflicting root copy of {obsolete}')
with ZipFile(root / 'archive/Understory-First-Walk.zip') as archive:
    for name in ['River.png', 'Plants.png', 'Habitats.png']:
        art = root / 'docs/art' / name
        expect(art.read_bytes() == archive.read(name), f'Changed approved artwork: {name}')
        expect('art/' + name in brief, f'Missing reference: {name}')

presets = dict((int(k), float(hour)) for k, hour in re.findall(
    r'(\d+):\s*([0-9.]+)', next(s for s in clock.splitlines() if s.startswith('const PRESETS'))))
for key, decimal in {1:6.25, 2:12.5, 3:18.25, 4:22.0}.items():
    label = f'{int(decimal):02}:{round(decimal % 1 * 60):02} · {key}'
    expect(presets.get(key) == decimal and label in brief, f'Preset mismatch: {label}')
expect('30-minute' in brief and 'const DAY_SECONDS := 1800.0' in clock, 'Check day length')
expect('120 × 120 m' in brief, 'Check core dimensions')
if errors:
    sys.exit('\n'.join(errors))
print('PASS active documents, local links, reference PNGs, clock defaults and core size')
