"""Build a compact 5x7 bitmap font for the HUD."""
from pathlib import Path
import struct
import zlib

out = Path(__file__).resolve().parents[1] / "art"
glyphs = {
"A":"0E11111F111111","B":"1E11111E11111E","C":"0F10101010100F",
"D":"1E11111111111E","E":"1F10101E10101F","F":"1F10101E101010",
"G":"0F10101711110F","H":"1111111F111111","I":"1F04040404041F",
"J":"0702020212120C","K":"11121418141211","L":"1010101010101F",
"M":"111B1515111111","N":"11191915131311","O":"0E11111111110E",
"P":"1E11111E101010","Q":"0E11111115120D","R":"1E11111E141211",
"S":"0F10100E01011E","T":"1F040404040404","U":"1111111111110E",
"V":"11111111110A04","W":"11111115151B11","X":"11110A040A1111",
"Y":"11110A04040404","Z":"1F01020408101F",
"0":"0E11131519110E","1":"040C040404040E","2":"0E11010204081F",
"3":"1E01010E01011E","4":"02060A121F0202","5":"1F10101E01011E",
"6":"0E10101E11110E","7":"1F010204080808","8":"0E11110E11110E",
"9":"0E11110F01010E","/":"01010204081010","-":"0000001F000000",
":":"00040400040400",".":"00000000000C0C",",":"00000000000C08","!":"04040404040004",
" ":"00000000000000","|":"04040404040404","[":"0E08080808080E",
"]":"0E02020202020E","+":"0004041F040400","?":"0E110102040004",
}
width,height=128,64
pixels=bytearray(width*height*4)
lines=['info face="Moonveil" size=8 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0',
       'common lineHeight=9 base=8 scaleW=128 scaleH=64 pages=1 packed=0',
       'page id=0 file="pixel.png"',f'chars count={len(glyphs)}']
for i,(ch,rows) in enumerate(glyphs.items()):
    x,y=(i%16)*8,(i//16)*10
    for row in range(7):
        bits=int(rows[row*2:row*2+2],16)
        for col in range(5):
            if bits & (1<<(4-col)):
                p=((y+row)*width+x+col)*4
                pixels[p:p+4]=b"\xff\xff\xff\xff"
    lines.append(f'char id={ord(ch)} x={x} y={y} width=5 height=7 xoffset=0 yoffset=1 xadvance=6 page=0 chnl=15')
def chunk(t,d):
    return struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d)&0xffffffff)
raw=b"".join(b"\0"+pixels[y*width*4:(y+1)*width*4] for y in range(height))
(out/"pixel.png").write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",width,height,8,6,0,0,0))+chunk(b"IDAT",zlib.compress(raw))+chunk(b"IEND",b""))
(out/"pixel.fnt").write_text("\n".join(lines)+"\n",encoding="utf-8")
