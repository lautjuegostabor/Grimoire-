#!/usr/bin/env python3
"""Sye v1: immutable approved SVGs, state palettes, custom SF Symbol export.
No additional dependencies beyond the existing SwiftDraw build tool.
"""
import argparse
import copy
import gzip
import hashlib
import json
import pathlib
import re
import subprocess
import tempfile
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parents[1]
NS = 'http://www.w3.org/2000/svg'
ET.register_namespace('', NS)
SHA = '0687f3b4869e3a04feb6c358fbae527fd67263bfc78e12de2bd8c8d72d67ff1a'
ANCHOR = '#13ab57'
BLACK = ('#202020', '#a6a6a6')
BLUE = ('#72a9d6', '#a9cbe5')
GREEN = ('#6caf86', '#a7ccb5')
RED = ('#d58188', '#e3b0b4')
YELLOW = ('#cba14d', '#e4cd92')
PALETTES = dict.fromkeys(('avion', 'wifi', 'oscuro'), BLACK)
PALETTES.update(dict.fromkeys(('airdrop', 'bluetooth', 'vpn', 'linterna', 'wifi_alt'), BLUE))
PALETTES.update(dict.fromkeys(('datos', 'datos_alt', 'datos_router', 'hotspot', 'renovar_firma'), GREEN))
PALETTES.update(dict.fromkeys(('grabacion', 'silencio', 'no_molestar'), RED))
PALETTES.update(dict.fromkeys(('nocturna', 'punto_blanco'), YELLOW))


def source_and_routes(root):
    pack = root / 'Artwork' / 'SyeV1'
    raw = gzip.decompress((pack / 'approved-v6.json.gz').read_bytes())
    assert hashlib.sha256(raw).hexdigest() == SHA, 'Sye v1 approved SVG bytes changed'
    sources = json.loads(raw)
    manifest = json.loads((pack / 'manifest.json').read_text())
    assert manifest['family'] == 'Sye v1' and manifest['source_sha256'] == SHA
    assert len(sources) == 29 and all(n.endswith('.svg') for n in sources)
    # AirDrop is the only replacement; keep the approved V6 archive immutable.
    sources['AirDrop A.svg'] = (pack / 'AirDrop-revised.svg').read_text()
    controls = json.loads((root / 'controls.json').read_text())
    mapping = manifest['controls']
    assert set(mapping).isdisjoint(manifest['unchanged_controls'])
    assert set(mapping) | set(manifest['unchanged_controls']) == {c['id'] for c in controls}
    routes = {}
    used = set()
    for control in controls:
        cid = control['id']
        if cid not in mapping:
            continue
        for state in ('on', 'off', 'charging'):
            if not control.get(state):
                continue
            name = control[state]['asset']
            choice = mapping[cid]
            source = (choice[state] if isinstance(choice, dict) else choice) + '.svg'
            assert source in sources and name not in routes, (cid, state, source)
            used.add(source)
            # Battery states and the selected red lock retain the approved colors.
            palette = PALETTES.get(cid) if state == 'on' and cid not in ('ahorro', 'rotacion') else None
            routes[name] = (source, palette)
    assert len(routes) == 46 and used == set(sources)
    return sources, routes


def specs(routes):
    out = {name + '_sye': spec for name, spec in routes.items()}
    for name, suffix, palette in (('cc_wifi_on', '_blue', BLUE),
                                  ('cc_wifi_on', '_green', GREEN),
                                  ('cc_wifi_alt_on', '_green', GREEN)):
        out[name + '_sye' + suffix] = (routes[name][0], palette)
    assert len(out) == 49
    return out


def expected_asset_names(root):
    _, routes = source_and_routes(root)
    names = set(specs(routes))
    return names | {n + '_xl' for n in names}


def hex_color(value):
    value = value.lower()
    if re.fullmatch(r'#[0-9a-f]{3}', value):
        value = '#' + ''.join(c * 2 for c in value[1:])
    assert re.fullmatch(r'#[0-9a-f]{6}', value), value
    return value


def marked_svg(source, scale):
    """Preserve curves/strokes; label paint layers with unique solid colors.
    SwiftDraw expands strokes to filled paths, including arcs and round caps.
    The labels let us restore the original alpha/state palette after export.
    """
    original = ET.fromstring(source)
    x, y, w, h = map(float, original.get('viewBox').split())
    assert x == y == 0 and w == h and w > 0
    markers = {}
    def marker(color, alpha):
        paint = (hex_color(color), alpha)
        if paint not in markers:
            markers[paint] = f'#a1{len(markers) + 1:04x}'
        return markers[paint]
    for node in original.iter():
        kind = node.tag.split('}')[-1]
        assert kind in ('svg', 'g', 'path', 'rect', 'circle'), kind
        if kind in ('svg', 'g'):
            assert 'opacity' not in node.attrib
            continue
        opacity = float(node.attrib.pop('opacity', '1'))
        for attr in ('fill', 'stroke'):
            paint = node.get(attr, 'none')
            alpha = opacity * float(node.attrib.pop(attr + '-opacity', '1'))
            if paint != 'none':
                assert 0 < alpha <= 1
                node.set(attr, marker(paint, alpha))
    assert markers
    # Same reduction factors as the existing themes. A transparent 24x24
    # geometry anchor prevents per-icon resizing from changing proportions.
    svg = ET.Element('{' + NS + '}svg', {'width': '29.629630', 'height': '29.629630',
        'viewBox': '-2.814815 -2.814815 29.629630 29.629630'})
    group = ET.SubElement(svg, '{' + NS + '}g', {'transform':
        f'translate(12 12) scale({scale / 100:.8f}) translate(-12 -12)'})
    normalized = ET.SubElement(group, '{' + NS + '}g', {'transform': f'scale({24 / w:.10f})'})
    for child in original:
        normalized.append(copy.deepcopy(child))
    ET.SubElement(svg, '{' + NS + '}path', {'fill': ANCHOR, 'fill-rule': 'nonzero',
        'd': 'M 0 0 L 24 0 L 24 24 L 0 24 Z M 0.25 0.25 L 0.25 23.75 L 23.75 23.75 L 23.75 0.25 Z'})
    return ET.tostring(svg, encoding='unicode'), {v: k for k, v in markers.items()}



def filled_svg(source, scale):
    """Expand every approved stroke to a closed fill before SwiftDraw.
    Use the same direct, annotated path format as the 147 working legacy
    symbols. Inkscape handles round joins, arcs, and stroke geometry.
    """
    import os
    import shutil
    from fontTools.svgLib.path import parse_path
    from fontTools.pens.svgPathPen import SVGPathPen
    from fontTools.pens.transformPen import TransformPen
    from fontTools.misc.transform import Transform

    exe = os.environ.get('GRIMOIRE_INKSCAPE') or shutil.which('inkscape')
    if not exe:
        exe = '/Applications/Inkscape.app/Contents/MacOS/inkscape'
    with tempfile.TemporaryDirectory() as tmp:
        src = pathlib.Path(tmp) / 'input.svg'
        dst = pathlib.Path(tmp) / 'outlined.svg'
        src.write_text(source)
        subprocess.run([exe, str(src), '--export-type=svg',
                        '--export-filename=' + str(dst), '--export-plain-svg',
                        '--actions=select-all:all;object-to-path;object-stroke-to-path'],
                       check=True, capture_output=True)
        original = ET.parse(dst).getroot()

    x, y, w, h = map(float, original.get('viewBox').split())
    assert x == y == 0 and w == h and w > 0
    factor = 96 / w * scale / 100
    offset = 48 * (1 - scale / 100)
    transform = Transform(factor, 0, 0, factor, offset, offset)
    svg = ET.Element('{' + NS + '}svg', {'width': '118.518519',
        'height': '118.518519', 'viewBox': '-11.259259 -11.259259 118.518519 118.518519'})
    style = ET.SubElement(svg, '{' + NS + '}style')
    rules = []
    markers = {}

    def add_path(d, fill, rule, alpha, anchor=False):
        i = len(rules) // 3
        label = ANCHOR if anchor else f'#a1{i + 1:04x}'
        if not anchor:
            markers[label] = (hex_color(fill), alpha)
        level = 'primary' if alpha >= .9 else 'secondary'
        classes = f'monochrome-{i} multicolor-{i}:custom hierarchical-{i}:{level}'
        ET.SubElement(svg, '{' + NS + '}path', {'class': classes,
            'fill': label, 'fill-rule': rule, 'd': d})
        rules.extend((f'.monochrome-{i} {{ fill:#000000; }}',
                      f'.multicolor-{i}:custom {{ fill:{label}; }}',
                      f'.hierarchical-{i}:{level} {{ fill:#000000; }}'))

    def walk(node):
        kind = node.tag.split('}')[-1]
        # The only transform in the approved artwork is an identity group.
        if 'transform' in node.attrib:
            assert node.attrib['transform'] == 'translate(12.0 12.0) rotate(0.0) scale(1 1) translate(-12.0 -12.0)', node.attrib
        if kind in ('svg', 'g'):
            assert 'opacity' not in node.attrib
            for child in node:
                walk(child)
        elif kind == 'defs':
            assert not list(node)
        elif kind == 'path':
            a = dict(node.attrib)
            a.update(dict(x.split(':', 1) for x in a.get('style', '').split(';') if ':' in x))
            fill = a.get('fill', '#000000')
            alpha = float(a.get('opacity', '1')) * float(a.get('fill-opacity', '1'))
            if fill == 'none' or alpha == 0:
                return
            assert a.get('stroke', 'none') == 'none', a
            pen = SVGPathPen(None, ntos=lambda v: f'{v:.6f}')
            parse_path(a['d'], TransformPen(pen, transform))
            add_path(pen.getCommands(), fill, a.get('fill-rule', 'nonzero'), alpha)
        else:
            raise ValueError('Unexpected outlined element ' + kind)
    walk(original)
    assert markers
    add_path('M0 0 L96 0 L96 96 L0 96 Z M1 1 L1 95 L95 95 L95 1 Z',
             ANCHOR, 'nonzero', 1.0, anchor=True)
    style.text = '\n' + '\n'.join(rules) + '\n'
    return ET.tostring(svg, encoding='unicode'), markers


def recolor_export(exported, markers, palette):
    """Restore actual alpha for off/approved battery states; reuse existing
    Pastel two-tone colors for the ordinary activated states.
    """
    classes = {}
    seen = set()
    pattern = re.compile(r'\.multicolor-(\d+):custom\s*\{([^}]+)\}', re.I)
    for match in pattern.finditer(exported):
        body = match.group(2).lower()
        hits = [m for m in (*markers, ANCHOR) if m in body]
        if not hits:
            continue
        assert len(hits) == 1, hits
        label = hits[0]
        seen.add(label)
        if label == ANCHOR:
            classes[match.group(1)] = (label, 0.0)
        else:
            color, alpha = markers[label]
            if palette and color == '#ffffff':
                color = palette[0 if alpha >= 0.9 else 1]
                alpha = 1.0
            classes[match.group(1)] = (color, alpha)
    assert seen == set(markers) | {ANCHOR}, ('missing exported paint layers', set(markers) - seen)
    assert classes
    rule = re.compile(r'(\.(monochrome|multicolor|hierarchical)-(\d+)(?::[\w-]+)?\s*\{)([^}]*)(\})')
    def patch(match):
        index = match.group(3)
        if index not in classes:
            return match.group(0)
        color, alpha = classes[index]
        body = re.sub(r'(?<![-\w])(?:fill-opacity|opacity)\s*:[^;}]*(?:;|$)', '', match.group(4))
        if match.group(2) == 'multicolor':
            body, count = re.subn(r'(?<![-\w])fill\s*:[^;}]*(?:;|$)', f'fill:{color};', body)
            assert count == 1, (index, body)
        return match.group(1) + body.rstrip().rstrip(';') + f'; fill-opacity:{alpha:g}; ' + ('opacity:0; ' if alpha == 0 else '') + match.group(5)
    exported = rule.sub(patch, exported)
    tree = ET.fromstring(exported)
    for node in tree.iter():
        indexes = {m.group(1) for cls in node.get('class', '').split()
                   if (m := re.fullmatch(r'(?:monochrome|multicolor|hierarchical)-(\d+)(?::[\w-]+)?', cls))}
        matched = indexes & classes.keys()
        if matched:
            assert len(matched) == 1, indexes
            color, alpha = classes[next(iter(matched))]
            node.set('fill-opacity', f'{alpha:g}')
            if alpha == 0:
                node.set('opacity', '0')
            if node.get('fill', '').lower() in markers:
                node.set('fill', color)
    final = ET.tostring(tree, encoding='unicode')
    assert not any(marker in final.lower() for marker in markers), 'unrestored color marker'
    assert re.search(r'\.multicolor-\d+:custom\s*\{[^}]*#13ab57[^}]*opacity:0', final, re.I)
    return final


def check_source(root):
    sources, routes = source_and_routes(root)
    appearance = (root / 'Shared' / 'AppearancePreference.swift').read_text()
    block = appearance.split('private static let syeOverrides: Set<String> = [', 1)[1].split(']', 1)[0]
    assert set(re.findall(r'"(cc_[^"]+)"', block)) == set(routes), 'Sye route mismatch'
    assert 'case .syeV1: return "Sye v1"' in appearance
    for source in sources.values():
        for scale in (88 * .85 * 1.03 * .98, .85 * 1.03 * .98 * 100):
            marked_svg(source, scale)
    assert len(expected_asset_names(root)) == 98
    print('Sye v1: approved source hash, 29 SVGs, 46 state routes, 98 size/color assets verified.')


def generate(root, assets, scale, xl_scale):
    check_source(root)
    sources, routes = source_and_routes(root)
    cache = {}
    count = 0
    for name, (source, palette) in specs(routes).items():
        for suffix, base_factor in (('', scale), ('_xl', xl_scale)):
            # Optical sizing: original alternate vectors stay untouched.
            # Wi-Fi alternate is narrower; data alternate has finer strokes.
            boost = {'Wi-Fi alternativo.svg': 1.20, 'Datos alternativos.svg': 1.08}.get(source, 1.0)
            factor = base_factor * boost
            key = (source, factor)
            if key not in cache:
                marked, markers = filled_svg(sources[source], factor)
                with tempfile.TemporaryDirectory() as tmp:
                    src = pathlib.Path(tmp) / 'source.svg'
                    dst = pathlib.Path(tmp) / 'symbol.svg'
                    src.write_text(marked)
                    # Explicit same artwork for every weight keeps the approved strokes.
                    args = ['swiftdraw', str(src), '--format', 'sfsymbol', '--output', str(dst)]
                    for option in ('--insets', '--ultralight-insets', '--black-insets'):
                        args += [option, '0,0,0,0']
                    subprocess.run(args, check=True)
                    cache[key] = (dst.read_text(), markers)
                    print('Sye outlined and exported:', source, factor, 'layers:', len(markers), flush=True)
            exported, markers = cache[key]
            asset = name + suffix
            folder = assets / (asset + '.symbolset')
            folder.mkdir(exist_ok=True)
            (folder / (asset + '.svg')).write_text(recolor_export(exported, markers, palette))
            (folder / 'Contents.json').write_text(json.dumps({'info': {'author': 'xcode', 'version': 1},
                'properties': {}, 'symbols': [{'filename': asset + '.svg', 'idiom': 'universal'}]}))
            count += 1
    expected = expected_asset_names(root)
    assert count == len(expected) and all((assets / (n + '.symbolset') / 'Contents.json').is_file() for n in expected)
    return count


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--verify-assets', type=pathlib.Path)
    args = parser.parse_args()
    check_source(ROOT)
    if args.verify_assets:
        names = {item.get('Name') for item in json.loads(args.verify_assets.read_text())}
        missing = expected_asset_names(ROOT) - names
        assert not missing, ('missing Sye compiled assets', sorted(missing))
