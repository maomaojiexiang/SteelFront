# usage: audit_additive.py <stock dump> <mod dump> <allow.json> <entries.tsv> <out.md> <donor asset path> <version>
# A stock asset may only gain things: new objects, new list entries, new values next to the old ones.
# Rule per field: every token of the stock value must still be in the modded value (multiset). A replaced value,
# a removed list entry or a removed object fails the audit unless "asset|ObjectType|Field" is in allow.json.
# Limit: internal pointers are compared by target type only, so a pointer moved to another object of the same type is not seen.
import re, sys, json, collections

stock_f, mod_f, allow_f, entries_f, out_f, donor, ver, borrow_f = sys.argv[1:9]

def load(f):
    A = {}; cur = None; obj = None
    for l in open(f, encoding='utf-8-sig', errors='replace'):
        l = l.rstrip('\n')
        if l.startswith('#### '): cur = l[5:]; A[cur] = []; obj = None; continue
        if l.startswith('## '): obj = {'_t': l[3:].strip()}; A[cur].append(obj); continue
        if obj is not None and ' = ' in l:
            k, v = l.strip().split(' = ', 1); obj[k] = v
    return A

def ident(o):
    m = re.search(r'ExportedGuid=([0-9a-f-]+) InternalId=-?\d+ IsExported=(\w+)', o.get('__InstanceGuid', ''))
    return m.group(1) if m and m.group(2) == 'True' else None

def sig(o):
    return tuple(sorted((k, re.sub(r'InternalId=-?\d+', '', v)) for k, v in o.items()))

TOK = re.compile(r'[^\s;{}()=\[\],]+')
def tokens(v): return collections.Counter(TOK.findall(re.sub(r'\[\d+\]\{', '{', v or '')))  # list sizes may grow

S, M = load(stock_f), load(mod_f)
cfg = json.load(open(allow_f, encoding='utf-8-sig'))
allow = cfg.get('edits') or {}
donor_pat = cfg.get('donor') or '(?!)'
borrow_allow = cfg.get('borrow') or {}
used_allow = set()
viol = []; summary = []
for n in S:
    s, m = S[n], M.get(n, [])
    cs = collections.Counter(sig(o) for o in s); cm = collections.Counter(sig(o) for o in m)
    gone = [dict(x) for x in (cs - cm).elements()]
    new = [dict(x) for x in (cm - cs).elements()]
    added = 0; grew = collections.Counter()
    for a in gone:
        cand = [b for b in new if b['_t'] == a['_t'] and ident(b) == ident(a)]
        if not cand:
            viol.append((n, a['_t'], '(object)', 'stock object removed or replaced', '')); continue
        b = max(cand, key=lambda b: sum(1 for k in a if a.get(k) == b.get(k)))
        new.remove(b)
        for f in sorted(set(a) | set(b)):
            if f == '__InstanceGuid' or a.get(f) == b.get(f): continue
            missing = tokens(a.get(f)) - tokens(b.get(f))
            if not missing:
                grew[f] += 1; continue
            key = f'{n}|{a["_t"]}|{f}'
            if key in allow: used_allow.add(key); grew[f + ' (allowed)'] += 1; continue
            viol.append((n, a['_t'], f, (a.get(f) or '')[:160], (b.get(f) or '')[:160]))
    added = len(new)
    summary.append((n, added, dict(grew)))

ent = [l.rstrip('\n').split('\t') for l in open(entries_f, encoding='utf-8-sig') if l.strip()]
kinds = collections.Counter((e[0], e[1]) for e in ent)
dfold = donor.rsplit('/', 1)[0].lower() + '/'
donor_data = [e[2] for e in ent if e[1] == 'DATA' and e[2].lower().startswith(dfold)]
for d in donor_data: viol.append((d, '', '(asset)', 'donor vehicle asset changed', ''))
unused = sorted(set(allow) - used_allow)
# still borrowed from the donor vehicle: every reference from an own asset to a stock asset that matches the donor pattern
borrow = collections.defaultdict(set)
for l in open(borrow_f, encoding='utf-8-sig'):
    p = l.rstrip('\n').split('\t')
    if len(p) == 3 and re.search(donor_pat, p[1]): borrow[(p[1], p[2])].add(p[0].rsplit('/', 1)[-1])
borrow_rows = []
for (tg, ty), users in sorted(borrow.items()):
    why = next((r for k, r in borrow_allow.items() if re.search(k, f'{tg}|{ty}')), None)
    if why is None: viol.append((tg, ty, '(borrowed)', 'own asset still references the donor: ' + ', '.join(sorted(users))[:120], ''))
    borrow_rows.append((tg, ty, why, users))

L = [f'# Shared stock assets touched by v{ver}', '',
     'Every stock asset below only **gains** entries; no stock value is replaced (checked field by field on every build).',
     'Frosty writes a touched asset as a whole, so another mod that touches the same asset conflicts: the later mod wins.', '',
     '| entries | added | data changed (stock) | bundle-only (stock) |', '|---|---|---|---|']
for t in ('Ebx', 'Res', 'Chunk'):
    L.append(f'| {t} | {kinds[(t,"added")]} | {kinds[(t,"DATA")]} | {kinds[(t,"bundle-only")]} |')
L += ['', f'Audit: {"PASS" if not viol else "FAIL"} - {len(S)} stock ebx compared, {len(viol)} violations.', '']
groups = collections.defaultdict(list)
for n, added, grew in summary:
    g = 'levels (unlock id tables)' if re.search(r'(^|/)levels?/', n, re.I) and not n.lower().endswith('_win32') else \
        'network registries' if n.lower().endswith('networkregistry_win32') else \
        'team data' if '/Teams/' in n else 'localization (merged by plugin)' if n.startswith('Localization/') else 'other'
    groups[g].append((n, added, grew))
for g in sorted(groups):
    L.append(f'## {g} ({len(groups[g])})')
    for n, added, grew in sorted(groups[g]):
        L.append(f'- `{n}` +{added} objects' + (', grown: ' + ', '.join(f'{k}' for k in grew) if grew else ''))
    L.append('')
L.append(f'## still borrowed from the donor ({len(borrow_rows)})')
for tg, ty, why, users in borrow_rows: L.append(f'- `{tg}` ({ty}) <- {len(users)} own assets' + (f' - allowed: {why}' if why else ' - **NOT ALLOWED**'))
L.append('')
if viol:
    L.append('## VIOLATIONS')
    for v in viol: L.append(f'- `{v[0]}` {v[1]} {v[2]}: `{v[3]}` -> `{v[4]}`')
if unused: L += ['', 'Unused allow entries: ' + ', '.join(unused)]
open(out_f, 'w', encoding='utf-8').write('\n'.join(L) + '\n')
print(f'audit {"PASS" if not viol else "FAIL"}: {len(S)} stock ebx, {len(viol)} violations, allowed {len(used_allow)}, donor data {len(donor_data)}, borrowed from donor {len(borrow_rows)} (allowed {sum(1 for r in borrow_rows if r[2])})')
for v in viol[:20]: print('VIOLATION', *v[:3])
sys.exit(1 if viol else 0)
