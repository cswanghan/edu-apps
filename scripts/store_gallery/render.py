"""Compose eight App Store posters from native portrait captures for each localization."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from functools import lru_cache
from hashlib import sha256
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2]
SOURCE = Path(__file__).resolve().parent
LANGUAGES = ("zh-Hans", "en-US")
DEVICES = {"iphone": (1320, 2868), "ipad": (2064, 2752)}
# Lighter and darker stock colors are paired by scene, as in Xingya 1.1.1.
PAPER = [
    ("#FAD961", "#F6AC62"), ("#F7C4AE", "#E99A8E"),
    ("#B8DAEB", "#80B9DE"), ("#F5B26C", "#EC8B54"),
    ("#E6D2ED", "#CAA9DF"), ("#C8E0C5", "#95C1A1"),
    ("#F7DBA7", "#E8B572"), ("#C9D6EF", "#AABADD"),
]
NAMES = {
    "inkhanzi": ("墨字", "InkHanzi", 1), "elementa": ("元物质", "Elementa", 2),
    "anatomia": ("解剖", "Anatomia", 5), "atlasgo": ("图行", "AtlasGo", 5),
    "poemsprout": ("诗芽", "PoemSprout", 5), "phonix": ("音标", "Phonix", 1),
    "earscape": ("耳界", "Earscape", 3), "chrono": ("时序", "Chrono", 6),
    "cardseq": ("卡序", "CardSeq", 7), "zipp": ("疾读", "Zipp", 0),
}
INK = "#27252A"

@lru_cache
def font_path():
    for p in [Path("/System/Library/Fonts/PingFang.ttc"), *Path("/System/Library/AssetsV2").glob("com_apple_MobileAsset_Font*/*/AssetData/PingFang.ttc")]:
        if p.is_file():
            return str(p)
    raise RuntimeError("Install PingFang SC to reproduce the artwork.")

@lru_cache(maxsize=256)
def font(size, weight):
    return ImageFont.truetype(font_path(), size, index={"regular":3, "medium":7, "bold":11}[weight])

def fitted(lines, width, initial, minimum, weight):
    for size in range(round(initial), round(minimum)-1, -1):
        face = font(size, weight)
        if max(face.getlength(s) for s in lines) <= width:
            return face
    raise ValueError(f"Copy does not fit: {lines}")

def wrap(text, width, face, english):
    words = text.split() if english else list(text)
    join = " " if english else ""
    lines, line = [], ""
    for word in words:
        candidate = join.join([line, word]) if line else word
        if line and face.getlength(candidate) > width:
            lines.append(line)
            line = word
        else:
            line = candidate
    return lines + [line]

@lru_cache
def icon(slug):
    pathname, = (ROOT/slug).glob("*/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
    return Image.open(pathname).convert("RGB")

@lru_cache
def copy_rows(slug):
    records = [row.split("|") for row in (SOURCE/"copy"/(slug+".txt")).read_text().splitlines() if row]
    if len(records)!=8 or any(len(row)!=6 or any(len(row[i].split("／")) != 2 for i in [1,4]) for row in records):
        raise ValueError(f"Expected eight localized captions for {slug}")
    return records

def rounded_mask(size, radius):
    mask=Image.new("L",size)
    ImageDraw.Draw(mask).rounded_rectangle((0,0,size[0]-1,size[1]-1),radius=radius,fill=255)
    return mask

def compose(raw, out, slug, lang, device, index):
    w,h = DEVICES[device]
    english = lang == "en-US"
    phone = device == "iphone"
    serial, title, caption = copy_rows(slug)[index][3:] if english else copy_rows(slug)[index][:3]
    upper, lower = PAPER[(NAMES[slug][2]+index)%len(PAPER)]
    canvas = Image.new("RGB",(w,h),upper)
    drawing = ImageDraw.Draw(canvas)
    drawing.polygon([(0,int(h*.432)), (w,int(h*.28)), (w,h), (0,h)], fill=lower)
    # Light pencil strokes follow the rising diagonal, outside the device.
    layer=Image.new("RGBA",(w,h)); pen=ImageDraw.Draw(layer)
    for dx,dy,k in [(.852,.314,1),(.872,.323,.90),(.017,.676,.62)]:
        x,y=int(w*dx),int(h*dy)
        pen.line([(x,y),(x+round(.045*w*k),y-round(.019*h*k)),(x+round(.10*w*k),y-round(.029*h*k))],fill=(50,42,45,64),width=max(2,round(w*.002)))
    canvas.paste(layer,mask=layer.getchannel("A"))
    left = int(w*.089); right=w-left
    brand_y=round(h*.042)
    glyph=round(h*.027)
    logo=icon(slug).resize((glyph,glyph),Image.Resampling.LANCZOS)
    canvas.paste(logo,(left,brand_y),rounded_mask(logo.size,round(glyph*.22)))
    brand = f"{NAMES[slug][int(english)]}   /   {serial}"
    brand_font = fitted([brand],right-left-glyph*1.3,h*.016,h*.012,"medium")
    drawing.text((left+round(glyph*1.35),brand_y+glyph//2),brand,font=brand_font,anchor="lm",fill=INK)
    drawing.line([(left,round(h*.081)),(right,round(h*.081))],fill=Image.blend(Image.new("RGB",(1,1),upper),Image.new("RGB",(1,1),INK),.23).getpixel((0,0)),width=max(1,round(w*.0016)))
    lines=title.split("／")
    headline=fitted(lines,right-left,h*(.049 if phone else .051),h*.026,"bold")
    for i,s in enumerate(lines):
        drawing.text((left,round(h*(.101+.056*i))),s,font=headline,fill=INK,anchor="lt")
    cap_font=font(round(h*(.0168 if phone else .0175)),"regular")
    caps=wrap(caption,right-left,cap_font,english)
    if len(caps)>2: raise ValueError(f"Caption overflows {slug}/{lang}/{index}")
    for i,line in enumerate(caps):
        drawing.text((left,round(h*(.236+.023*i))),line,font=cap_font,fill=INK,anchor="lt")
    with Image.open(raw) as source:
        source=ImageOps.exif_transpose(source).convert("RGB")
        if source.width >= source.height or (phone and source.width/source.height>.60) or (not phone and source.width/source.height<.68):
            raise ValueError(f"Expected native {device} portrait: {raw} {source.size}")
        limit=(int(w*(.687 if phone else .765)),int(h*.675))
        preview=ImageOps.contain(source,limit,Image.Resampling.LANCZOS)
    pw,ph=preview.size; x=(w-pw)//2; y=round(h*.968)-ph
    radius=round(pw*(.074 if phone else .044)); bezel=round(w*(.008 if phone else .005))
    box=(x-bezel,y-bezel,x+pw+bezel,y+ph+bezel)
    shadow=Image.new("L",(w,h)); ImageDraw.Draw(shadow).rounded_rectangle(tuple(a+b for a,b in zip(box,(0,round(h*.007),0,round(h*.007)))),radius=radius+bezel,fill=95)
    canvas.paste("#3E3844",(0,0,w,h),shadow.filter(ImageFilter.GaussianBlur(round(w*.019))))
    drawing.rounded_rectangle(box,radius=radius+bezel,fill="#322F30")
    canvas.paste(preview,(x,y),rounded_mask(preview.size,radius))
    out.parent.mkdir(parents=True,exist_ok=True)
    canvas.save(out,format="PNG",compress_level=4)

def render_set(raw, target, slug, lang, device):
    inputs=sorted((raw/slug/lang/device).glob("*.png"))
    if [p.name[:3] for p in inputs]!=[f"{i:02d}-" for i in range(1,9)]:
        raise ValueError(f"Missing or extra scenes in {slug}/{lang}/{device}: {[p.name for p in inputs]}")
    hashes=[]
    for p in inputs:
        with Image.open(p) as im:
            hashes.append(sha256(im.convert("RGB").tobytes()).digest())
    if len(set(hashes))<8:
        raise ValueError(f"Repeated UI screenshot in {slug}/{lang}/{device}")
    for i,src in enumerate(inputs):
        compose(src,target/slug/lang/device/src.name,slug,lang,device,i)
    print(f"{slug}/{lang}/{device}: 8",flush=True)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("apps",nargs="*",choices=list(NAMES))
    p.add_argument("--raw",type=Path,default=ROOT/".build/store-gallery/raw")
    p.add_argument("--output",type=Path,default=ROOT/"release/store-gallery")
    p.add_argument("--language",choices=LANGUAGES)
    p.add_argument("--device",choices=list(DEVICES))
    a=p.parse_args()
    jobs=[(a.raw,a.output,s,l,d) for s in a.apps or NAMES for l in ([a.language] if a.language else LANGUAGES) for d in ([a.device] if a.device else DEVICES)]
    with ThreadPoolExecutor(max_workers=3) as workers:
        list(workers.map(lambda job:render_set(*job),jobs))
if __name__=="__main__": main()
