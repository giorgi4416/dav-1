"""Collects every player-facing English string (the translation keys) and reports which have
no Georgian translation in scripts/data/lang_ka.gd.  Usage: python3 tools/i18n/extract.py [--list]"""
import os, re, sys, json
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
STR = re.compile(r'"((?:[^"\\]|\\.)*)"')

# call sites whose string arguments are shown to the player
UI_CALL = re.compile(r'(tr|_menu_button|_section|_row|UiTheme\.button|UiTheme\.label|toast|hint|region_card|show_caption|show_card|_slider|_toggle|_overlay|_confirm|say|boss_bar)\(')
SKIP_FILES = {'sprite_meta.gd', 'rooms.gd', 'lang_ka.gd'}

def unescape(s):
    return s.encode('utf-8').decode('unicode_escape').encode('latin-1').decode('utf-8')

def keys():
    out = set()
    for d, _, fs in os.walk(os.path.join(ROOT, 'scripts')):
        for f in fs:
            if not f.endswith('.gd') or f in SKIP_FILES:
                continue
            src = open(os.path.join(d, f), encoding='utf-8').read()
            if f == 'story.gd':
                # every string value in the story data is player-facing, except ids/speaker keys/conditions
                for m in STR.finditer(src):
                    s = m.group(1)
                    if re.fullmatch(r'[a-z_0-9:>=]*', s) or s in ('name', 'text', 'lines', 'region', 'entries', 'if', 'set', 'title', 'sub', 'ability', 'intro', 'death'):
                        continue
                    out.add(unescape(s))
                continue
            for line in src.split('\n'):
                code = line.split('#')[0] if '"' not in line.split('#')[0][:1] else line
                interesting = UI_CALL.search(line) or 'HINTS' in f or re.search(r'\["(ilyan|eda|hymn|vessane|maelor|ondrel|cantor|osk|maud|tobiah|wren|aurel|)", "', line) \
                    or '"text":' in line or 'return "' in line or 'REGION_TITLES' in line or re.search(r'^\s*\["[a-z_]+", \d+, "h_', line)
                if not interesting:
                    continue
                for m in STR.finditer(line):
                    s = m.group(1)
                    if not re.search(r'[A-Za-z]{2}', s): continue
                    if re.fullmatch(r'[a-z_0-9./:%-]+', s): continue     # ids, anims, paths, sfx
                    if s.startswith('res://') or s in ('Vigil', ): pass
                    out.add(unescape(s))
    # multi-line constants shown to the player
    w = open(os.path.join(ROOT, 'scripts', 'world', 'world.gd'), encoding='utf-8').read()
    blk = w[w.index('const REGION_TITLES'):]
    blk = blk[:blk.index('}')]
    for m in STR.finditer(blk):
        if re.search(r'[A-Z][a-z]', m.group(1)): out.add(unescape(m.group(1)))
    pm = open(os.path.join(ROOT, 'scripts', 'ui', 'pause_menu.gd'), encoding='utf-8').read()
    blk = pm[pm.index('var basics :='):]
    blk = blk[:blk.index(']]') + 2]
    for m in STR.finditer(blk): out.add(unescape(m.group(1)))
    mn = open(os.path.join(ROOT, 'scripts', 'main.gd'), encoding='utf-8').read()
    m = re.search('const CREDITS := ' + '"' * 3 + '(.*?)' + '"' * 3, mn, re.S)
    if m: out.add(m.group(1))
    # Chapter Replay data: every "name"
    ch = open(os.path.join(ROOT, 'scripts', 'data', 'chapters.gd'), encoding='utf-8').read()
    for m in re.finditer(r'"name": "((?:[^"\\]|\\.)*)"', ch):
        out.add(unescape(m.group(1)))
    # region titles, room names
    rs = open(os.path.join(ROOT, 'scripts', 'data', 'rooms.gd'), encoding='utf-8').read()
    rooms = json.loads(rs[rs.index('{'):])
    for r in rooms.values():
        out.add(r['name'])
    return out

def main():
    ks = keys()
    ka_src = open(os.path.join(ROOT, 'scripts', 'data', 'lang_ka.gd'), encoding='utf-8').read() if os.path.exists(os.path.join(ROOT, 'scripts', 'data', 'lang_ka.gd')) else ''
    have = set()
    for m in re.finditer(r'^\t("(?:[^"\\]|\\.)*")\s*:', ka_src, re.M):
        have.add(unescape(m.group(1)[1:-1]))
    missing = sorted(k for k in ks if k not in have)
    if '--list' in sys.argv:
        for k in sorted(ks): print(json.dumps(k, ensure_ascii=False))
    print('keys: %d   translated: %d   missing: %d' % (len(ks), len(ks) - len(missing), len(missing)))
    for k in missing[:400]:
        print('MISSING', json.dumps(k, ensure_ascii=False))
    stale = sorted(have - ks)
    if stale: print('unused translations:', len(stale))

if __name__ == '__main__':
    main()
