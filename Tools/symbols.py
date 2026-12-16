import json, pathlib, subprocess, re, xml.etree.ElementTree as ET
root=pathlib.Path(__file__).resolve().parents[1]
assets=root/'Widget'/'Symbols.xcassets'
assets.mkdir(exist_ok=True)
info={'author':'xcode','version':1}
(assets/'Contents.json').write_text(json.dumps({'info':info}))
controls=json.loads((root/'controls.json').read_text())
assert len(controls)==29 and len({x['id'] for x in controls})==29
expected={s['asset']:s for c in controls for s in [c.get('on'),c.get('off'),c.get('charging')] if s}
assert len(expected)==50
import tempfile
ET.register_namespace('', 'http://www.w3.org/2000/svg')

number = r'[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?'
token = re.compile(number + r'|[A-Za-z]')
def coordinates(d):
    matches=list(token.finditer(d))
    assert not re.sub(r'[\s,]+','',token.sub('',d)), 'Unparsed path data'
    result=[]
    cmd=None
    pos=0
    for m in matches:
        t=m.group()
        if re.fullmatch('[A-Za-z]',t):
            assert t in 'MLCQSTHVZ', f'Unexpected path command {t}'
            cmd=t
            pos=0
            continue
        assert cmd is not None and cmd != 'Z'
        axis=0 if cmd=='H' else 1 if cmd=='V' else pos%2
        result.append((m,axis,float(t)))
        pos+=1
    return result


# Generate a full-sized geometry anchor before conversion, then hide only
# that layer in the exported symbol. All original visible fills stay solid.
NS='http://www.w3.org/2000/svg'
def scaled_path(d,factor,cx,cy):
    chunks=[]
    end=0
    for m,axis,v in coordinates(d):
        chunks.extend((d[end:m.start()],f'{(cx if axis==0 else cy)+factor*(v-(cx if axis==0 else cy)):.6f}'))
        end=m.end()
    chunks.append(d[end:])
    return ''.join(chunks)


def make_anchored(name,spec,scale):
    original=root/spec['file']
    xml=ET.parse(original).getroot()
    visible=list(xml.findall('{*}path'))
    # Derived state colors only: preserve every path in the approved source.
    if 'source_colors' in spec:
        assert [p.attrib['fill'].upper() for p in visible] == spec['source_colors'], name
        mapping = dict(zip(spec['source_colors'], spec['colors']))
        for p in visible:
            p.set('fill', mapping[p.attrib['fill'].upper()])
        for style in xml.findall('{*}style'):
            style.text = re.sub(r'#[0-9a-fA-F]{6}', lambda m: mapping.get(m.group(0).upper(), m.group(0)), style.text or '')
    count=len(visible)
    assert visible and [p.attrib['fill'].upper() for p in visible]==spec['colors'], name
    assert not any('opacity' in attr for p in visible for attr in p.attrib), name
    # Match the original glyph's rectangular extent, rather than a 96x96
    # square: a square anchor over-shrinks wide icons (as on the Wi-Fi test).
    coords=[(axis,v) for p in visible for _,axis,v in coordinates(p.attrib['d'])]
    x0,x1=min(v for a,v in coords if a==0),max(v for a,v in coords if a==0)
    y0,y1=min(v for a,v in coords if a==1),max(v for a,v in coords if a==1)
    cx,cy=(x0+x1)/2,(y0+y1)/2
    assert x1>x0 and y1>y0, name
    for p in visible:
        p.set('d',scaled_path(p.attrib['d'],scale/100,cx,cy))
    w=min(1,(x1-x0)/8,(y1-y0)/8)
    ring=f'M {x0} {y0} L {x1} {y0} L {x1} {y1} L {x0} {y1} Z M {x0+w} {y0+w} L {x0+w} {y1-w} L {x1-w} {y1-w} L {x1-w} {y0+w} Z'
    xml.set('width','118.518519')
    xml.set('height','118.518519')
    xml.set('viewBox','-11.259259 -11.259259 118.518519 118.518519')
    # Thin rectangular ring anchors the outer bounds without covering the artwork,
    # even if a host ignores transparency. Use a unique sentinel color.
    anchor=ET.SubElement(xml,'{'+NS+'}path',{
        'fill':'#13AB57','fill-rule':'nonzero',
        'class':f'monochrome-{count} multicolor-{count}:custom hierarchical-{count}:primary',
        'd':ring})
    style=xml.find('{*}style')
    assert style is not None
    style.text=(style.text or '')+f'\n.monochrome-{count} {{ fill:#000000; }}\n.multicolor-{count}:custom {{ fill:#13AB57; }}\n.hierarchical-{count}:primary {{ fill:#000000; }}\n'
    folder=assets/(name+'.symbolset')
    folder.mkdir(exist_ok=True)
    dest=folder/(name+'.svg')
    with tempfile.TemporaryDirectory() as tmp:
        source=pathlib.Path(tmp)/(name+'.svg')
        ET.ElementTree(xml).write(source,encoding='unicode')
        args=['swiftdraw',str(source),'--format','sfsymbol','--output',str(dest)]
        for option in ['--insets','--ultralight-insets','--black-insets']:
            args.extend([option,'0,0,0,0'])
        subprocess.run(args,check=True)
    svg=dest.read_text()
    # SwiftDraw assigns one layer per path. Locate the unique sentinel by
    # its exported multicolor CSS rather than assuming a particular index.
    matches=list(re.finditer(r'\.multicolor-(\d+):custom\s*\{([^}]+)\}',svg,re.I))
    sentinel=[m for m in matches if '#13ab57' in m.group(2).lower()]
    assert len(sentinel)==1, (name,'missing unique anchor annotation',[(m.group(1),m.group(2)) for m in matches])
    index=sentinel[0].group(1)
    pattern=re.compile(r'(\.(?:monochrome|multicolor|hierarchical)-'+index+r'(?:\:[\w-]+)?\s*\{)([^}]*)(\})')
    def transparent(m):
        body=re.sub(r'(?<![-\w])(?:fill-opacity|opacity)\s*:[^;}]*(?:;|$)','',m.group(2))
        return m.group(1)+body.rstrip().rstrip(';')+'; opacity:0; fill-opacity:0; '+m.group(3)
    svg,n=pattern.subn(transparent,svg)
    assert n>=3,(name,'missing render-mode annotations',n)
    tree=ET.fromstring(svg)
    if name in ('cc_chatgpt_r2_button_v2', 'cc_chatgpt_r2_button_v2_small', 'cc_chatgpt_r2_button_v2_xl'):
        # SwiftDraw may assign multiple layers the same hierarchy. Explicitly
        # annotate the generated layer indexes by actual solid multicolor fill.
        target = {'#595959':'secondary','#ffffff':'primary','#4c4c4c':'tertiary'}
        layer_levels = {}
        for color,level in target.items():
            hits=[m.group(1) for m in matches if color in m.group(2).lower()]
            assert len(hits)==1,(name,color,hits)
            layer_levels[hits[0]]=level
        assert len(layer_levels)==3
        eye_index=next(i for i,v in layer_levels.items() if v=='tertiary')
        def update_hierarchy(value):
            return re.sub(r'hierarchical-(\d+):(?:primary|secondary|tertiary)',lambda m:'hierarchical-'+m.group(1)+':'+layer_levels.get(m.group(1),m.group(0).split(':')[-1]),value)
        for node in tree.iter():
            if node.tag.endswith('style') and node.text:
                node.text=update_hierarchy(node.text)
                # The lens is a physical cutout in the dome; if the host
                # enforces monochrome, clear the lens layer instead of painting
                # it white on white. Full multicolor retains its solid fill.
                node.text=re.sub(r'(\.monochrome-'+eye_index+r'\s*\{)([^}]*)(\})',lambda m:m.group(1)+m.group(2).rstrip().rstrip(';')+'; -sfsymbols-clear-behind:true; '+m.group(3),node.text)
            if 'class' in node.attrib:
                node.set('class',update_hierarchy(node.get('class')))
        print(name,'explicit hierarchy',layer_levels,'monochrome lens cutout',eye_index)
    if name in ('cc_renew_signing_button', 'cc_renew_signing_button_small', 'cc_renew_signing_active', 'cc_renew_signing_active_small', 'cc_renew_signing_button_xl', 'cc_renew_signing_active_xl'):
        # Same disjoint geometry and hierarchy as the working Plumpy clock.
        # The shield has a physical hole in its first path. In forced
        # monochrome, the check layer must remain a knockout rather than fill it.
        assert len(visible) == 2 and visible[0].attrib['d'].count('M') == 2
        assert visible[1].attrib['d'].count('M') == 1
        levels={}
        for color,level in zip((c.lower() for c in spec['colors']), ('secondary','primary')):
            hits=[m.group(1) for m in matches if color in m.group(2).lower()]
            assert len(hits)==1,(name,color,hits)
            levels[hits[0]]=level
        def shield_hierarchy(value):
            return re.sub(r'hierarchical-(\d+):(?:primary|secondary|tertiary)',lambda m:'hierarchical-'+m.group(1)+':'+levels.get(m.group(1),m.group(0).split(':')[-1]),value)
        for node in tree.iter():
            if node.tag.endswith('style') and node.text:
                node.text=shield_hierarchy(node.text)
                check_index=next(i for i,level in levels.items() if level=='primary')
                node.text=re.sub(r'(\.monochrome-'+check_index+r'\s*\{)([^}]*)(\})',
                    lambda m:m.group(1)+m.group(2).rstrip().rstrip(';')+'; -sfsymbols-clear-behind:true; '+m.group(3),node.text)
            if 'class' in node.attrib:
                node.set('class',shield_hierarchy(node.get('class')))
        print(name,'disjoint shield/check geometry, explicit hierarchy',levels)
    anchor_nodes=0
    for node in tree.iter():
        classes=node.attrib.get('class','').split()
        if any(c==f'monochrome-{index}' or c.startswith(f'multicolor-{index}:') or c.startswith(f'hierarchical-{index}:') for c in classes):
            node.set('opacity','0')
            node.set('fill-opacity','0')
            anchor_nodes+=1
    assert anchor_nodes>0,(name,'anchor class not present in exported geometry')
    # Audit the visible layers against the source catalog.
    final=ET.tostring(tree,encoding='unicode')
    for color in [p.attrib['fill'] for p in visible]:
        assert color.lower() in final.lower(), (name,color)
    assert re.search(r'\.multicolor-'+index+r':custom\s*\{[^}]*opacity:0',final)
    if name in ('cc_chatgpt_r2_button_v2', 'cc_chatgpt_r2_button_v2_small', 'cc_chatgpt_r2_button_v2_xl'):
        for idx,level in layer_levels.items():
            assert 'hierarchical-'+idx+':'+level in final,(name,idx,level)
        assert '-sfsymbols-clear-behind:true' in final
    dest.write_text(final)
    (folder/'Contents.json').write_text(json.dumps({'info':info,'properties':{},'symbols':[{'filename':dest.name,'idiom':'universal'}]}))
    print(f'{name}: visible scale {scale}%, anchor layer {index}, hidden in {n} CSS rules and {anchor_nodes} nodes')


# Generate monochrome symbols from the already validated geometry. Retain the
# anchor, hierarchy and cutouts; only the visible layers get new color/alpha.
def make_mono(name, spec, active):
    source = assets / (name + '.symbolset') / (name + '.svg')
    tree = ET.parse(source).getroot()
    def luminance(color):
        rgb = [int(color[i:i+2], 16) for i in (1, 3, 5)]
        return sum(v*w for v,w in zip(rgb, (0.2126, 0.7152, 0.0722)))
    colors = {c.lower() for c in spec['colors']}
    primary = (min if active else max)(colors, key=luminance)
    # Based on the original Plumpy active-black alpha (75% / 34.902%).
    # White primary is softened to 85%; the secondary layer remains 34.902%.
    color = '#000000' if active else '#FFFFFF'
    primary_alpha = '0.75' if active else '0.85'
    layers = {}
    for style in tree.iter():
        if not style.tag.endswith('style') or not style.text:
            continue
        for m in re.finditer(r'\.multicolor-(\d+):custom\s*\{([^}]+)\}', style.text, re.I):
            fill = re.search(r'(?<![-\w])fill\s*:\s*(#[0-9a-f]{6})', m.group(2), re.I)
            if fill and fill.group(1).lower() in colors:
                layers[m.group(1)] = primary_alpha if fill.group(1).lower() == primary else '0.34902'
    assert layers and set(layers.values()) <= {primary_alpha, '0.34902'}, name
    assert primary_alpha in layers.values(), name
    rule = re.compile(r'(\.(monochrome|multicolor|hierarchical)-(\d+)(?::[\w-]+)?\s*\{)([^}]*)(\})')
    def recolor(m):
        if m.group(3) not in layers:
            return m.group(0)  # transparent geometry anchor unchanged
        body = re.sub(r'(?<![-\w])(?:fill-opacity|opacity)\s*:[^;}]*(?:;|$)', '', m.group(4))
        if m.group(2) == 'multicolor':
            body = re.sub(r'(?<![-\w])fill\s*:[^;}]*(?:;|$)', '', body)
            body = body.strip().strip(';').strip()
            body = (body + '; ' if body else '') + 'fill:' + color
        body = body.strip().strip(';').strip()
        return m.group(1) + (body + '; ' if body else '') + 'opacity:' + layers[m.group(3)] + '; ' + m.group(5)
    for node in tree.iter():
        if node.tag.endswith('style') and node.text:
            node.text = rule.sub(recolor, node.text)
        classes = node.get('class', '')
        match = re.search(r'\bmulticolor-(\d+):custom\b', classes)
        if match and match.group(1) in layers:
            node.set('opacity', layers[match.group(1)])
            node.attrib.pop('fill-opacity', None)
    final = ET.tostring(tree, encoding='unicode')
    assert 'opacity:' + primary_alpha in final and 'opacity:0' in final, name
    folder = assets / (name + '_mono.symbolset')
    folder.mkdir(exist_ok=True)
    dest = folder / (name + '_mono.svg')
    dest.write_text(final)
    (folder/'Contents.json').write_text(json.dumps({'info':info,'properties':{},'symbols':[{'filename':dest.name,'idiom':'universal'}]}))

# Existing themes retain their exact geometry. Pastel XL removes the old 12%
# reduction only (13.64% bigger than the existing effective scale).
SCALE = 88 * 0.85 * 1.03 * 0.98
XL_SCALE = SCALE / 0.88
theme = json.loads((root/'theme-assets.json').read_text())
active_names = {s['asset'] for c in controls for s in (c.get('on'), c.get('charging')) if s}
for name,spec in expected.items():
    make_anchored(name,spec,SCALE)
    make_mono(name,spec,name in active_names)
    small = dict(spec)
    if name == 'cc_wifi_on':
        small.update(file='Artwork/cc_wifi_on_small.svg', colors=['#72A9D6','#A9CBE5','#A9CBE5'])
    make_anchored(name+'_small',small,SCALE)
    make_anchored(name+'_xl',small,XL_SCALE)
for spec in list(theme['overrides'].values()) + theme['additional']:
    make_anchored(spec['asset'],spec,SCALE)
required = set(expected) | {n+s for n in expected for s in ('_small','_xl','_mono')} | {s['asset'] for s in list(theme['overrides'].values()) + theme['additional']}
assert len(required)==221
assert all((assets/(n+'.symbolset')/'Contents.json').exists() for n in required)
print(f'Validated {len(required)} symbols: regular {SCALE:.3f}%, XL {XL_SCALE:.3f}% and monochrome alpha layers')