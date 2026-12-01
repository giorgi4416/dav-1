"""Progression solver: proves every guardian, memory and upgrade is reachable with the abilities
the player has at that point (approximate platformer physics on the compiled room grid)."""
import os, sys, json, re
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
src = open(os.path.join(ROOT, 'scripts', 'data', 'rooms.gd')).read()
ROOMS = json.loads(src[src.index('{'):])

cell = {}
owner = {}
for rid, r in ROOMS.items():
    x0, y0 = r['pos']
    for y, row in enumerate(r['rows']):
        for x, ch in enumerate(row):
            cell[(x0 + x, y0 + y)] = ch
            owner[(x0 + x, y0 + y)] = rid

OPEN_GATES = set()
def solid(c, ab):
    ch = cell.get(c, '#')
    if ch == '#': return True
    if ch == 'G': return ROOMS[owner[c]]['gates'] not in OPEN_GATES
    if ch == 'V': return 'edas_melody' not in ab
    if ch == 'D': return False
    return False

def blocks(c, ab):
    ch = cell.get(c, '#')
    return solid(c, ab) or ch in '^w'

def standable(c, ab):
    x, y = c
    if blocks(c, ab) or blocks((x, y - 1), ab):
        return False
    below = cell.get((x, y + 1), '#')
    return solid((x, y + 1), ab) or below == '=' or cell.get(c) == '~'

def clear_path(a, b, ab):
    (x1, y1), (x2, y2) = a, b
    top = min(y1, y2)
    # L-shaped arc: rise in place, then traverse; or traverse then drop (both checked for head room)
    def col_clear(x, ya, yb):
        for y in range(min(ya, yb) - 1, max(ya, yb) + 1):
            if blocks((x, y), ab): return False
        return True
    def row_clear(y, xa, xb):
        for x in range(min(xa, xb), max(xa, xb) + 1):
            if blocks((x, y), ab) or blocks((x, y - 1), ab): return False
        return True
    return (col_clear(x1, y1, top) and row_clear(top, x1, x2) and col_clear(x2, top, y2)) 

def neighbours(c, ab):
    x, y = c
    # tuned to player.gd: single jump ~66px (4 tiles), double ~111px (6), run-jump ~5 tiles, dash +3.6
    H = 6 if 'rising_verse' in ab else 4
    R = 5 + (3 if 'echo_step' in ab else 0) + (1 if 'rising_verse' in ab else 0)
    out = []
    in_water = cell.get(c) == '~'
    for dx in range(-R, R + 1):
        for dy in range(-H, 12):
            if dx == 0 and dy == 0: continue
            n = (x + dx, y + dy)
            if n not in cell or not standable(n, ab): continue
            up = -dy
            reach = R if up <= 1 else (R - 1 if up <= 3 else max(2, R - 2))
            if dy > 0: reach = R + min(dy, 4)
            if abs(dx) > reach and not in_water: continue
            if clear_path(c, n, ab):
                out.append(n)
    # drop through one-way platform
    if cell.get((x, y + 1)) == '=':
        yy = y + 2
        while (x, yy) in cell and not standable((x, yy), ab) and not blocks((x, yy), ab) and yy < y + 30: yy += 1
        if (x, yy) in cell and standable((x, yy), ab): out.append((x, yy))
    if in_water:
        for d in [(0, -1), (0, 1), (1, 0), (-1, 0)]:
            n = (x + d[0], y + d[1])
            if n in cell and not blocks(n, ab) and (cell.get(n) == '~' or standable(n, ab)): out.append(n)
    return out

def reach_from(start, ab):
    # gates open when their Silent Bell is reachable and Toll Strike is known; iterate to a fixpoint
    OPEN_GATES.clear()
    while True:
        seen = _reach(start, ab)
        new = set()
        if 'toll_strike' in ab:
            for c in seen:
                pass
            for (bx, by), rid in BELLS:
                # the Toll Strike wave flies horizontally at chest height: same room, roughly the same level
                if any((bx + dx, by + dy) in seen and owner.get((bx + dx, by + dy)) == rid for dx in range(-8, 9) for dy in range(-1, 2)):
                    new.add(ROOMS[rid]['gates'])
        # great bells ('k') answer Eda's remembered song: they open once the first memory is reachable
        mem = MEMPOS.get('memory:mem_lullaby')
        if mem and any((mem[0] + dx, mem[1] + dy) in seen for dx in range(-2, 3) for dy in range(-3, 6)):
            for (bx, by), rid in GREAT_BELLS:
                if any((bx + dx, by + dy) in seen and owner.get((bx + dx, by + dy)) == rid for dx in range(-4, 5) for dy in range(-2, 3)):
                    new.add(ROOMS[rid]['gates'])
        if new <= OPEN_GATES:
            return seen
        OPEN_GATES.update(new)

BELLS = [(c, owner[c]) for c, ch in cell.items() if ch == 'b']
GREAT_BELLS = [(c, owner[c]) for c, ch in cell.items() if ch == 'k']
MEMPOS = {}
for _rid, _r in ROOMS.items():
    for _y, _row in enumerate(_r['rows']):
        for _x, _ch in enumerate(_row):
            if _r['legend'].get(_ch, '').startswith('memory:'):
                MEMPOS[_r['legend'][_ch]] = (_r['pos'][0] + _x, _r['pos'][1] + _y)

def _reach(start, ab):
    seen = {start}
    stack = [start]
    while stack:
        c = stack.pop()
        for n in neighbours(c, ab):
            if n not in seen:
                seen.add(n); stack.append(n)
    return seen

def markers():
    res = {}
    for rid, r in ROOMS.items():
        x0, y0 = r['pos']
        for y, row in enumerate(r['rows']):
            for x, ch in enumerate(row):
                spec = r['legend'].get(ch)
                if ch == 'S': res['start'] = (x0 + x, y0 + y)
                if ch == 'D': res['seal'] = (x0 + x, y0 + y)
                if spec and spec.split(':')[0] in ('boss', 'memory', 'relic', 'heart', 'pin', 'npc'):
                    res[spec] = (x0 + x, y0 + y)
    return res

def near(seen, p, r=2):
    x, y = p
    return any((x + dx, y + dy) in seen for dx in range(-r, r + 1) for dy in range(-3, 6))

M = markers()
# Region I must be completable with no abilities: memory → great bell → belfry → Abbess
_s0 = reach_from(M['start'], set())
print('Region I: first memory reachable:', near(_s0, M['memory:mem_lullaby'], 2), '| Nave bell gate opens:', 'parish_nave' in OPEN_GATES)
ok_r1 = near(_s0, M['memory:mem_lullaby'], 2) and 'parish_nave' in OPEN_GATES
stages = [([], 'boss:abbess'), (['echo_step'], 'boss:warden'), (['echo_step', 'toll_strike'], 'boss:ondrel'),
          (['echo_step', 'toll_strike', 'rising_verse'], 'boss:cantor'),
          (['echo_step', 'toll_strike', 'rising_verse', 'edas_melody'], 'boss:hymn')]
ok = True
for ab, goal in stages:
    seen = reach_from(M['start'], set(ab))
    hit = near(seen, M[goal], 3)
    ok &= hit
    print('%-48s -> %-12s %s' % ('+'.join(ab) or '(no abilities)', goal, 'REACHABLE' if hit else '** UNREACHABLE **'))
    if goal == 'boss:warden':
        print('   seal before verses is a wall; seal tile reachable:', near(seen, M['seal'], 3))
# before the first ability, the orchard must NOT be reachable (gate works)
seen0 = reach_from(M['start'], set())
sealed = not any(owner[c] == 'orchard_groves' for c in seen0)
ok &= sealed
print('orchard sealed without Echo Step:', sealed)
seen2 = reach_from(M['start'], {'echo_step', 'toll_strike'})
sealed2 = not any(owner[c].startswith('underchoir') for c in seen2)
ok &= sealed2
print('underchoir sealed without Rising Verse:', sealed2)
full = reach_from(M['start'], {'echo_step', 'toll_strike', 'rising_verse', 'edas_melody'})
for k, p in sorted(M.items()):
    if k.split(':')[0] in ('memory', 'relic', 'heart', 'pin', 'npc'):
        hit = near(full, p, 3)
        ok &= hit
        print('  %-30s %-20s %s' % (k, owner[p], 'ok' if hit else '** UNREACHABLE **'))
ok &= ok_r1
print('ALL REACHABLE' if ok else 'PROBLEMS FOUND')
