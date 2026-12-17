#!/usr/bin/env python3
"""Nocturna, a shared palette for every family, size and control state.
Derived from exported symbol geometry, never modifies approved SVG sources.
"""
import argparse
import json
import pathlib
import re
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parents[1]
PALETTES = {
    'gray': ('#9c9ca4', '#54545c'),
    'green': ('#84a17b', '#4c6452'),
    'blue': ('#789bc5', '#485b78'),
    'purple': ('#8170cf', '#504574'),
    'yellow': ('#ccac64', '#645c44'),
    'red': ('#be747a', '#704b53'),
}
ROLES = dict.fromkeys(('wifi', 'wifi_alt', 'hotspot', 'renovar_firma'), 'green')
ROLES.update(dict.fromkeys(('datos', 'datos_alt', 'datos_router', 'datos_glummy', 'wifi_glummy_blue', 'airdrop', 'vpn', 'linterna'), 'blue'))
ROLES.update(dict.fromkeys(('rotacion', 'grabacion', 'silencio', 'no_molestar'), 'red'))
ROLES.update(dict.fromkeys(('ahorro', 'punto_blanco', 'nocturna'), 'yellow'))
ROLES['bluetooth'] = 'purple'
ANCHOR = '#13ab57'
RULE = re.compile(r'(\.multicolor-(\d+):custom\s*\{)([^}]*)(\})', re.I)
FILL = re.compile(r'(?<![-\w])fill\s*:\s*(#[0-9a-f]{6}|#[0-9a-f]{3})(?=\s*[;}]|\s*$)', re.I)
OPACITY = re.compile(r'(?<![-\w])fill-opacity\s*:\s*([0-9.]+)', re.I)

def asset_roles(root):
    from sye_symbols import expected_asset_names
    catalog = json.loads((root / 'controls.json').read_text())
    theme = json.loads((root / 'theme-assets.json').read_text())
    roles = {}
    for item in catalog:
        cid = item['id']
        for state in ('on', 'off', 'charging'):
            if not item.get(state):
                continue
            asset = item[state]['asset']
            role = 'green' if state == 'charging' else ROLES.get(cid, 'gray') if state == 'on' else 'gray'
            roles[asset] = (role, cid, state)
    for original, spec in theme['overrides'].items():
        roles[spec['asset']] = roles[original]
    for spec in theme['additional']:
        asset = spec['asset']
        roles[asset] = ('green', 'wifi_alt' if 'alt' in asset else 'wifi', 'on')
    legacy = dict(roles)
    legacy.update({n + '_xl': value for n, value in roles.items() if not n.startswith('cc_glummy_')})
    assert len(legacy) == 147
    for name in expected_asset_names(root):
        unscaled = name.removesuffix('_xl')
        original = unscaled.split('_sye', 1)[0]
        role, cid, state = roles[original]
        if cid == 'ahorro' and state == 'on':
            role = 'red'
        legacy[name] = (role, cid, state)
    assert len(legacy) == 245
    return legacy

def hex6(c):
    c = c.lower()
    return '#' + ''.join(x * 2 for x in c[1:]) if len(c) == 4 else c

def rgb(c):
    c = hex6(c)
    return tuple(int(c[i:i+2], 16) for i in (1, 3, 5))

def light(c):
    r, g, b = rgb(c)
    return .2126*r + .7152*g + .0722*b

def chromatic(c):
    v = rgb(c)
    return max(v) - min(v) >= 16

def recolor(svg, role, cid, state, sye):
    """Change paint only. Keep paths, symbol template and anchor intact."""
    layers = {}
    for m in RULE.finditer(svg):
        fill = FILL.search(m.group(3))
        if not fill:
            continue
        color = hex6(fill.group(1))
        if color == ANCHOR:
            continue
        opacity = OPACITY.search(m.group(3))
        alpha = float(opacity.group(1)) if opacity else 1.0
        layers[m.group(2)] = (color, alpha)
    assert layers, (cid, state, 'missing visible multicolor layers')
    colors = {c for c, a in layers.values() if a > 0}
    assert colors
    chroma = {c for c in colors if chromatic(c)}
    # Existing Pastel colors encode the stronger shade as the darker one.
    main_chroma = min(chroma, key=light) if chroma else None
    neutral = colors - chroma
    # Dark-primary legacy Wi-Fi/plane/dark-mode and QR have explicit dark main.
    dark_primary = bool(neutral and min(map(light, neutral)) < 50 and max(map(light, neutral)) > 90)
    strongest_neutral = (min if dark_primary else max)(neutral, key=light) if neutral else None
    mapped = {}
    for index, (color, alpha) in layers.items():
        if alpha == 0:
            continue
        target_role = role
        if sye and cid in ('ahorro', 'rotacion') and not chromatic(color):
            target_role = 'gray'
        if chromatic(color):
            primary = color == main_chroma
        else:
            primary = alpha >= .9 and color == strongest_neutral
        # Keep the separate tertiary detail of character icons.
        tertiary = role == 'gray' and not chromatic(color) and len(neutral) >= 3 and color != strongest_neutral and color == min(neutral, key=light)
        paint = '#44444c' if tertiary else PALETTES[target_role][0 if primary else 1]
        mapped[index] = paint
    assert mapped
    def patch(m):
        paint = mapped.get(m.group(2))
        if paint is None:
            return m.group(0)
        body = FILL.sub('fill:' + paint, m.group(3), count=1)
        # Partial-alpha layers are represented by the darker reference tone.
        body = re.sub(r'(?<![-\w])(?:fill-opacity|opacity)\s*:[^;}]*(?:;|$)', '', body)
        return m.group(1) + body.rstrip().rstrip(';') + '; fill-opacity:1; ' + m.group(4)
    # CSS multicolor rules use the recolored paint; other rendering modes stay unchanged.
    out = RULE.sub(patch, svg)
    tree = ET.fromstring(out)
    for node in tree.iter():
        classes = node.get('class', '').split()
        ids = {m.group(1) for c in classes if (m := re.fullmatch(r'multicolor-(\d+):custom', c))}
        for index in ids & mapped.keys():
            if 'fill' in node.attrib:
                node.set('fill', mapped[index])
            if 'fill-opacity' in node.attrib:
                node.set('fill-opacity', '1')
    # Geometry/template must remain byte-for-byte identical at the element/attribute level.
    old = ET.fromstring(svg)
    geometry = lambda root: [(n.tag, {k:v for k,v in n.attrib.items() if k not in ('fill', 'fill-opacity', 'opacity')}) for n in root.iter()]
    assert geometry(old) == geometry(tree), 'geometry changed'
    result = ET.tostring(tree, encoding='unicode')
    assert all(color in result for color in mapped.values())
    return result

def check_source(root):
    roles = asset_roles(root)
    appearance = (root / 'Shared' / 'AppearancePreference.swift').read_text()
    assert 'case .muted: return "Nocturna"' in appearance
    assert 'usesMutedPalette ? name + "_muted" : name' in appearance
    assert set(ROLES.values()) <= set(PALETTES)
    assert roles['cc_wifi_on'][0] == 'green'
    assert roles['cc_datos_on_sye'][0] == 'blue'
    assert roles['cc_bluetooth_on_sye'][0] == 'purple'
    assert roles['cc_rotacion_on'][0] == 'red'
    assert roles['cc_ahorro_on_sye'][0] == 'red'
    assert roles['cc_ahorro_charging_sye'][0] == 'green'
    return roles

def generate(root, assets):
    roles = check_source(root)
    for name, (role, cid, state) in roles.items():
        src = assets / (name + '.symbolset')
        assert (src / (name + '.svg')).is_file(), name
        asset = name + '_muted'
        dest = assets / (asset + '.symbolset')
        dest.mkdir(exist_ok=True)
        data = json.loads((src / 'Contents.json').read_text())
        assert len(data['symbols']) == 1
        data['symbols'][0]['filename'] = asset + '.svg'
        (dest / 'Contents.json').write_text(json.dumps(data))
        svg = (src / (name + '.svg')).read_text()
        (dest / (asset + '.svg')).write_text(recolor(svg, role, cid, state, '_sye' in name))
    return len(roles)

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--verify-assets', type=pathlib.Path)
    args = parser.parse_args()
    roles = check_source(ROOT)
    if args.verify_assets:
        compiled = {x.get('Name') for x in json.loads(args.verify_assets.read_text())}
        missing = {name + '_muted' for name in roles} - compiled
        assert not missing, ('missing Nocturna symbols', sorted(missing))
    print(f'Nocturna: {len(roles)} expected palette assets; geometry sources unchanged.')
