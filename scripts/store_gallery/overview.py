"""Create contact sheets and a browsable offline index for the finished store art."""
from html import escape
from pathlib import Path
from PIL import Image, ImageDraw
from render import NAMES, DEVICES, LANGUAGES, ROOT, font

gallery=ROOT/'release/store-gallery'
previews=gallery/'previews'
previews.mkdir(parents=True,exist_ok=True)
sections=[]
for slug,(cn,en,_) in NAMES.items():
    files=sorted((gallery/slug/'zh-Hans'/'iphone').glob('*.png'))
    if len(files)!=8:continue
    sheet=Image.new('RGB',(1152,1264),'#FAF8F2');draw=ImageDraw.Draw(sheet)
    draw.text((20,18),cn+'   /   '+en,fill='#24242A',font=font(29,'bold'),anchor='lt')
    for i,file in enumerate(files):
        with Image.open(file) as im:
            im.thumbnail((273,594),Image.Resampling.LANCZOS)
            sheet.paste(im,(18+(i%4)*282,60+(i//4)*602))
    sheet.save(previews/(slug+'.jpg'),quality=89,optimize=True)
    articles=[]
    for lang in LANGUAGES:
        for device,(w,h) in DEVICES.items():
            srcs=sorted((gallery/slug/lang/device).glob('*.png'))
            if len(srcs)!=8:continue
            title=('简体中文' if lang=='zh-Hans' else 'English')+' · '+('iPhone' if device=='iphone' else 'iPad')
            thumbs=''.join(f'<a href="{p.relative_to(gallery)}"><img loading="lazy" src="{p.relative_to(gallery)}" alt="{escape(en)} {escape(p.stem[3:])}"></a>' for p in srcs)
            articles.append(f'<details><summary>{title} · {w} × {h}</summary><div class="strip">{thumbs}</div></details>')
    sections.append(f'<section id="{slug}"><h2>{cn} <small>{en}</small></h2><a href="previews/{slug}.jpg"><img class="board" loading="lazy" src="previews/{slug}.jpg" alt="{cn} 八张商店海报"></a>{"".join(articles)}</section>')
title='EduApps 商店截屏'
(gallery/'index.html').write_text(f'''<!doctype html><html lang="zh-Hans"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>{title}</title><style>
*{{box-sizing:border-box}}body{{max-width:1050px;margin:0 auto;padding:24px;color:#25272a;background:#faf8f2;font:16px -apple-system,BlinkMacSystemFont,sans-serif}}h1{{font-size:32px}}h2{{border-top:1px solid #bcb5a8;padding-top:22px}}small{{font-size:.7em;color:#53545b}}section{{margin:36px 0 58px}}img.board{{display:block;width:min(100%,620px);height:auto}}summary{{cursor:pointer;padding:12px 0}}.strip{{display:grid;grid-template-columns:repeat(4,1fr);gap:8px}}.strip img{{width:100%;height:auto}}a{{color:#285d71}}nav{{display:flex;flex-wrap:wrap;gap:12px}}@media(max-width:600px){{.strip{{grid-template-columns:repeat(2,1fr)}}}}
</style><h1>{title}</h1><nav>{' '.join(f'<a href="#{s}">{v[0]}</a>' for s,v in NAMES.items())}</nav>{''.join(sections)}</html>''')
