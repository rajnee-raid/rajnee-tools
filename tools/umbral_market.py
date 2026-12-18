# Genera RajneeTools/data/Market.lua con datos de Umbral Market (EU · PvP · Horda, casa 113)
import json, statistics, sys, time
import os
D = os.environ.get("UMBRAL_DIR", "/tmp/umbral") + "/"
it = json.load(open(D + 'items.json'))
hi = json.load(open(D + 'history.json'))
F = it['fields']; ix = {f: i for i, f in enumerate(F)}
items = {}
for r in it['rows']:
    id_ = r[ix['id']]
    plain = r[ix['bkey']] == ''
    e = items.get(id_)
    if e is None:
        e = items[id_] = {'name': r[ix['name']], 'q': r[ix['q']], 'cls': r[ix['cls']], 'sub': r[ix['sub']], 'ilvl': r[ix['ilvl']], 'req': r[ix['req']],
                          'minp': None, 'mkt': None, 'qty': 0, 'spd': r[ix['sold_per_day']] or 0, 'rate': r[ix['sale_rate']] or 0, 'minall': None, 'avg': r[ix['avg_sale']]}
    mp = r[ix['minp']]
    if mp:
        e['minall'] = mp if e['minall'] is None else min(e['minall'], mp)
    if plain:
        e['name'] = r[ix['name']]; e['minp'] = mp; e['mkt'] = r[ix['mkt']]; e['qty'] = r[ix['qty']] or 0
        e['spd'] = r[ix['sold_per_day']] or 0; e['rate'] = r[ix['sale_rate']] or 0; e['avg'] = r[ix['avg_sale']]
days = hi['days']; hf = {f: i for i, f in enumerate(hi['fields'])}
# Cambios de mercado: desde ese día, el historial anterior ya no vale para esos objetos (otras condiciones)
#  · 2026-12-18 (hotfix del 17 dic): hierbas x2 y Black Lotus extra -> hierbas y pociones/elixires/frascos
EVENTS = [
    {'ts': 1797552000, 'why': 'Hotfix 17 dic: hierbas x2 y Black Lotus extra',
     'match': lambda e: (e['cls'] == 7 and e['sub'] == 9) or (e['cls'] == 0 and e['sub'] in (1, 2, 3))},
]
def event_for(e):
    for ev in EVENTS:
        if ev['match'](e): return ev
last14 = len(days) - 14
for k, arr in hi['items'].items():
    id_ = int(k)
    e = items.get(id_)
    if not e: continue
    ev = event_for(e)
    start = last14
    if ev:
        start = max(last14, next((i for i, t in enumerate(days) if t >= ev['ts']), len(days)))
        e['reset'] = ev['ts']; e['avg'] = None  # el precio medio de venta de TSM es de antes del cambio
    vals = [d[hf['mkt']] for d in arr[start:] if d and d[hf['mkt']]]
    if ev and e.get('mkt'): vals.append(e['mkt'])  # y el de ahora mismo
    if vals:
        e['med14'] = int(statistics.median(vals)); e['lo14'] = min(vals); e['hi14'] = max(vals); e['n14'] = len(vals)
        mean = sum(vals) / len(vals)
        e['cv'] = int(round(100 * (statistics.pstdev(vals) / mean))) if len(vals) > 1 and mean else 0
        e['spark'] = [int(d[hf['mkt']]) if d and d[hf['mkt']] else 0 for d in arr[last14:]]
def lstr(s): return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
out = []
out.append('-- Datos de precios de WoW Forever: Data by Umbral Market (https://umbralmarket.com/forever)')
out.append('-- EU · PvP · Horda (casa %d). Generado %s UTC. No editar a mano.' % (hi['house'], time.strftime('%Y-%m-%d %H:%M', time.gmtime(it['ts']))))
out.append('RajneeMarket = {at = %d, house = %d, label = "EU · PvP · Horda", credit = "Data by Umbral Market", url = "https://umbralmarket.com/forever",' % (it['ts'], hi['house']))
out.append('events = {%s},' % ','.join('{at=%d,why=%s}' % (ev['ts'], lstr(ev['why'])) for ev in EVENTS))
out.append('fields = {"name","q","cls","sub","ilvl","req","minp","mkt","qty","spd","rate","minall","med14","lo14","hi14","n14","cv","spark","avg","reset"},')
out.append('items = {')
n = 0
for id_, e in sorted(items.items()):
    if not e['name']: continue
    spark = '{' + ','.join(str(x) for x in e.get('spark', [])) + '}'
    def v(x): return 'nil' if x is None else str(x)
    out.append('[%d]={%s,%d,%d,%d,%d,%d,%s,%s,%d,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s},' % (
        id_, lstr(e['name']), e['q'] or 0, e['cls'] or 0, e['sub'] or 0, e['ilvl'] or 0, e['req'] or 0,
        v(e['minp']), v(e['mkt']), e['qty'] or 0, round(e['spd'] or 0, 3), round(e['rate'] or 0, 3), v(e['minall']),
        v(e.get('med14')), v(e.get('lo14')), v(e.get('hi14')), v(e.get('n14')), v(e.get('cv')), spark, v(e.get('avg')), v(e.get('reset'))))
    n += 1
out.append('},')
out.append('recipes = {')
for p in ('tailoring', 'enchanting', 'first-aid'):
    r = json.load(open(D + 'rec-%s.json' % p))
    for x in r['recipes']:
        if not x.get('product'): continue
        reag = ','.join('{%d,%d}' % (a, b) for a, b in x['reagents'])
        out.append('{p=%s,r=%s,name=%s,out=%d,qty=%s,skill=%s,reag={%s}},' % (lstr(p), x['recipe'] if x['recipe'] else 'nil', lstr(x['name']), x['product'], x['qty'] or 1, x['skill'] if x['skill'] else 'nil', reag))
out.append('},')
out.append('}')
open(sys.argv[1], 'w', encoding='utf-8').write('\n'.join(out) + '\n')
print('items', n)
