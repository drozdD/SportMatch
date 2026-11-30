"""Downloads one SVG per sport into assets/sports/<id>.svg and prints the Dart map for AppConstants.sports.
Sources via api.iconify.design: mdi (Pictogrammers, Apache-2.0) and game-icons (CC BY 3.0, see assets/sports/LICENSE.md).
Run: python tools/fetch_sport_icons.py   (re-run after editing SPORTS; the output replaces the map in app_constants.dart)
"""
import pathlib, sys, urllib.request

# id: (Polish label, "set:icon")
SPORTS = {
    'badminton': ('Badminton', 'mdi:badminton'),
    'baseball': ('Baseball', 'mdi:baseball'),
    'running': ('Bieganie', 'mdi:run'),
    'billiards': ('Bilard', 'mdi:billiards'),
    'boxing': ('Boks', 'mdi:boxing-glove'),
    'bowling': ('Bowling', 'mdi:bowling'),
    'curling': ('Curling', 'mdi:curling'),
    'chess': ('Szachy', 'mdi:chess-knight'),
    'darts': ('Rzutki', 'mdi:bullseye-arrow'),
    'diving': ('Nurkowanie', 'mdi:diving-scuba'),
    'fencing': ('Szermierka', 'mdi:fencing'),
    'floorball': ('Unihokej', 'mdi:hockey-sticks'),
    'frisbee': ('Frisbee', 'game-icons:frisbee'),
    'futsal': ('Futsal', 'mdi:soccer-field'),
    'american_football': ('Futbol amerykański', 'mdi:football'),
    'gymnastics': ('Gimnastyka', 'mdi:gymnastics'),
    'golf': ('Golf', 'mdi:golf'),
    'minigolf': ('Minigolf', 'mdi:golf-tee'),
    'hiking': ('Wędrówki górskie', 'mdi:hiking'),
    'ice_hockey': ('Hokej na lodzie', 'mdi:hockey-puck'),
    'ice_skating': ('Jazda na łyżwach', 'game-icons:ice-skate'),
    'horse_riding': ('Jazda konna', 'mdi:horse-human'),
    'yoga': ('Joga', 'mdi:yoga'),
    'kayaking': ('Kajakarstwo', 'mdi:kayaking'),
    'karate': ('Karate', 'mdi:karate'),
    'kitesurfing': ('Kitesurfing', 'mdi:kitesurfing'),
    'cycling': ('Kolarstwo', 'mdi:bike'),
    'mountain_biking': ('Kolarstwo górskie', 'mdi:bike-pedal-mountain'),
    'basketball': ('Koszykówka', 'mdi:basketball'),
    'cricket': ('Krykiet', 'mdi:cricket'),
    'archery': ('Łucznictwo', 'game-icons:bow-arrow'),
    'mma': ('MMA', 'mdi:mixed-martial-arts'),
    'nordic_walking': ('Nordic walking', 'mdi:walk'),
    'padel': ('Padel', 'mdi:tennis-ball-outline'),
    'pickleball': ('Pickleball', 'game-icons:paddles'),
    'football': ('Piłka nożna', 'mdi:soccer'),
    'handball': ('Piłka ręczna', 'mdi:handball'),
    'water_polo': ('Piłka wodna', 'game-icons:water-polo'),
    'swimming': ('Pływanie', 'mdi:swim'),
    'roller_skating': ('Rolki', 'mdi:rollerblade'),
    'rugby': ('Rugby', 'mdi:rugby'),
    'rowing': ('Wioślarstwo', 'mdi:rowing'),
    'sledding': ('Saneczkarstwo', 'mdi:sledding'),
    'volleyball': ('Siatkówka', 'mdi:volleyball'),
    'beach_volleyball': ('Siatkówka plażowa', 'game-icons:beach-ball'),
    'gym': ('Siłownia', 'mdi:dumbbell'),
    'crossfit': ('Trening siłowy', 'mdi:weight-lifter'),
    'skateboarding': ('Deskorolka', 'mdi:skateboarding'),
    'jump_rope': ('Skakanka', 'mdi:jump-rope'),
    'snowboard': ('Snowboard', 'mdi:snowboard'),
    'spikeball': ('Spikeball', 'game-icons:spikeball'),
    'squash': ('Squash', 'mdi:racquetball'),
    'surfing': ('Surfing', 'mdi:surfing'),
    'sailing': ('Żeglarstwo', 'mdi:sail-boat'),
    'skiing': ('Narciarstwo zjazdowe', 'mdi:ski'),
    'cross_country_skiing': ('Narciarstwo biegowe', 'mdi:ski-cross-country'),
    'dance': ('Taniec', 'mdi:dance-ballroom'),
    'tennis': ('Tenis', 'mdi:tennis'),
    'table_tennis': ('Tenis stołowy', 'mdi:table-tennis'),
    'climbing': ('Wspinaczka', 'game-icons:mountain-climbing'),
}
assert len({v[1] for v in SPORTS.values()}) == len(SPORTS), 'icons must be unique'

out = pathlib.Path(__file__).resolve().parent.parent / 'assets' / 'sports'
out.mkdir(parents=True, exist_ok=True)
import json
bodies = {}
for prefix in {v[1].split(':')[0] for v in SPORTS.values()}:  # one bulk request per set (single requests get rate limited)
    names = ','.join(v[1].split(':')[1] for v in SPORTS.values() if v[1].startswith(prefix + ':'))
    req = urllib.request.Request(f'https://api.iconify.design/{prefix}.json?icons={names}', headers={'User-Agent': 'Mozilla/5.0'})
    data = json.load(urllib.request.urlopen(req))
    for n, ic in data['icons'].items():
        bodies[f'{prefix}:{n}'] = (ic['body'], data.get('width', 24), data.get('height', 24))
for sid, (_, icon) in SPORTS.items():
    if icon not in bodies:
        sys.exit(f'no icon {icon} for {sid}')
    body, w, h = bodies[icon]
    (out / f'{sid}.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" fill="currentColor">{body}</svg>', encoding='utf-8')

pl = {c: i for i, c in enumerate('aąbcćdeęfghijklłmnńoóprsśtuwyzźż')}
key = lambda label: [pl.get(c, 99) for c in label.lower().replace(' ', '')]
print(f'  // {len(SPORTS)} sports')
for sid, (label, _) in sorted(SPORTS.items(), key=lambda kv: key(kv[1][0])):
    print(f"    '{sid}': '{label}',")
