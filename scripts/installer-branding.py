from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

root=Path(__file__).resolve().parents[1]
out=root/'artifacts/customer-compat-msi/brand'
out.mkdir(parents=True,exist_ok=True)
fontroot=Path('C:/Windows/Fonts')
def font(size,bold=False): return ImageFont.truetype(str(fontroot/('segoeuib.ttf' if bold else 'segoeui.ttf')),size)
def logo(image,x,y,scale=1):
    d=ImageDraw.Draw(image)
    w,h=int(34*scale),int(37*scale)
    d.polygon([(x,y),(x+w,y),(x+w,y+h-9*scale),(x+w-9*scale,y+h),(x,y+h)],fill='#c71935')
    d.text((x+8*scale,y-3*scale),'E',font=font(int(32*scale),True),fill='white')
    left=x+w+9*scale
    d.text((left,y-1*scale),'Ege',font=font(int(21*scale),True),fill='#23262d')
    left2=left+d.textlength('Ege',font=font(int(21*scale),True))
    d.text((left2,y-1*scale),'BEST',font=font(int(21*scale),True),fill='#c71935')
    d.text((left,y+25*scale),'R E M O T E',font=font(int(9*scale)),fill='#475569')

dialog=Image.new('RGB',(493,312),'white'); d=ImageDraw.Draw(dialog)
d.rectangle((0,0,171,311),fill='#f3f4f7');d.rectangle((0,0,4,311),fill='#c71935')
logo(dialog,20,30,.85)
d.multiline_text((20,135),'Teknik destek,\nyakınınızda.',font=font(20,True),fill='#23262d',spacing=5)
d.multiline_text((20,225),'Kolay bağlantı.\nKontrol sizde.',font=font(12),fill='#64748b',spacing=5)
dialog.save(out/'dialog.bmp');dialog.save(out/'dialog.png')
banner=Image.new('RGB',(493,58),'white');logo(banner,345,11,.8)
ImageDraw.Draw(banner).line((0,57,492,57),fill='#e2e8f0')
banner.save(out/'banner.bmp')

def escape(text):
    result=''
    for char in text:
        if char in '\\{}': result+='\\'+char
        elif ord(char)>127: result+='\\u'+str(ord(char) if ord(char)<32768 else ord(char)-65536)+'?'
        else: result+=char
    return result
lines=(root/'installer/terms-tr.txt').read_text(encoding='utf8').splitlines()
rtf=r'{\rtf1\ansi\ansicpg1254\deff0{\fonttbl{\f0 Segoe UI;}}{\colortbl;\red35\green38\blue45;\red199\green25\blue53;}\viewkind4\uc1\f0\fs18\cf1 '
for index,line in enumerate(lines):
    heading=index<2 or (line[:1].isdigit() and '. ' in line) or line=='Kurulum onayı'
    rtf+= ('\\b\\cf2 ' if heading else '\\b0\\cf1 ')+escape(line)+'\\par\n'
rtf+='}'
(out/'terms-tr.rtf').write_text(rtf,encoding='ascii')
print(out)
