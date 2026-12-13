"""Source-level checks, not an engine parser or executable gameplay tests."""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
assert (ROOT / 'project.godot').is_file()
assert (ROOT / 'scenes/level_01.tscn').is_file()
s = (ROOT / 'scripts/dungeon_level.gd').read_text()
for key in ('bell','hide','ladder_up','ladder_down','seal','ledge','winch','drop','gate','secret'):
    assert ('"'+key+'"') in s, key
for filename in ('character.gd','guard.gd','dungeon_level.gd'):
    src = (ROOT / 'scripts' / filename).read_text()
    assert 'extends ' in src and 'func ' in src
for f in ROOT.joinpath('docs').glob('*.md'):
    assert f.stat().st_size > 1000
print('PASS: project files, documented systems and key action identifiers are present')
print('NOTE: No Godot parser, simulator or iPhone device test executed.')
