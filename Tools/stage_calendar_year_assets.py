#!/usr/bin/env python3
"""Stage approved Calendar/Year art using the same raster/alpha treatment as Hello."""
import hashlib
import struct
import zlib
from pathlib import Path
import urllib.request

root = Path(__file__).resolve().parent.parent
source = root / "Resources/CalendarYear"
widget = root / "Modules/HomeWidgets/Widget"
signature = b"\x89PNG\r\n\x1a\n"

def rgba(path):
    data = path.read_bytes()
    assert data.startswith(signature), path
    pos, chunks = 8, []
    while pos < len(data):
        n, tag = struct.unpack_from(">I4s", data, pos)
        body = data[pos+8:pos+8+n]
        assert zlib.crc32(tag+body) == struct.unpack_from(">I",data,pos+8+n)[0], path
        if tag == b"IHDR":
            w,h,depth,kind,c,f,interlace = struct.unpack(">IIBBBBB",body)
            assert (w,h,depth,kind,c,f,interlace)==(96,96,8,6,0,0,0), path
        elif tag == b"IDAT": chunks.append(body)
        elif tag == b"IEND": break
        pos += n+12
    raw = zlib.decompress(b"".join(chunks))
    assert len(raw)==96*(96*4+1), path
    stride=96*4
    prev=bytearray(stride)
    pixels=bytearray()
    for row in range(96):
        off=row*(stride+1)
        mode=raw[off]
        assert mode in range(5)
        cur=bytearray(raw[off+1:off+1+stride])
        for i in range(stride):
            a=cur[i-4] if i>=4 else 0
            b=prev[i]
            c=prev[i-4] if i>=4 else 0
            if mode==0: v=0
            elif mode==1: v=a
            elif mode==2: v=b
            elif mode==3: v=(a+b)//2
            else:
                p=a+b-c
                pa,pb,pc=abs(p-a),abs(p-b),abs(p-c)
                v=a if pa<=pb and pa<=pc else b if pb<=pc else c
            cur[i]=(cur[i]+v)&255
        pixels.extend(cur)
        prev=cur
    return bytes(pixels)

def png(alpha, rgb):
    assert len(alpha)==96*96
    def chunk(tag,body):
        return struct.pack(">I",len(body))+tag+body+struct.pack(">I",zlib.crc32(tag+body))
    raw=b"".join(b"\0"+b"".join(bytes((*rgb,a)) for a in alpha[y*96:(y+1)*96]) for y in range(96))
    return signature+chunk(b"IHDR",struct.pack(">IIBBBBB",96,96,8,6,0,0,0))+chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b"")

star=source/"Star.png"
assert hashlib.sha256(star.read_bytes()).hexdigest()=="2971ac6589068848f8bd7c6c10045075dbc153f96b9a770d413b3756c9cd2be0", "Owner star identity mismatch"
star_pixels=rgba(star)
assert not any(star_pixels[i] for i in range(len(star_pixels)) if i%4!=3), "Unexpected source RGB"
star_alpha=star_pixels[3::4]
assert max(star_alpha)==89
# The supplied star consists of a single 35% Plumpy layer. Restore full
# coverage for the elapsed state; the unelapsed state uses exactly 35%.
star_alpha=bytes((a*255+44)//89 for a in star_alpha)
back_alpha=rgba(widget/"CalendarYearBack.png")[3::4]
calendar_alpha=rgba(widget/"CalendarYearCalendar.png")[3::4]
assert max(back_alpha)==255 and 89 in back_alpha
# Reuse the exact pinned Hello calendar, not a newly colored replacement.
for theme in ("White","Grimoire"):
    assert rgba(widget/f"Hello{theme}-SmallInfoCalendar.png")[3::4]==calendar_alpha, "Hello calendar differs from approved source"
for theme,rgb in (("White",(255,255,255)),("Grimoire",(157,204,173))):
    for name,alpha in (("Star",star_alpha),("Back",back_alpha)):
        path=widget/f"CalendarYear{theme}{name}.png"
        path.write_bytes(png(alpha,rgb))
        assert rgba(path)[3::4]==alpha
font_url = "https://raw.githubusercontent.com/npwitk/Macintosh-Skeletal-Filled/b05579cb9ca055e8b895de22f873f932f78ce9e1/fonts/MacintoshSkeletalFilled.otf"
with urllib.request.urlopen(font_url, timeout=45) as response:
    font = response.read(8_000_001)
assert len(font) < 8_000_001 and font[:4] == b"OTTO", "Invalid heading font"
assert hashlib.sha1(b"blob " + str(len(font)).encode() + b"\0" + font).hexdigest() == "41da9907a70a9b8e2635b4a6041dc324943db736", "Heading font identity mismatch"
(widget / "CalendarYearHeader.otf").write_bytes(font)

print("Calendar/Year approved PNGs, Hello alpha layers and pinned heading font staged.")
