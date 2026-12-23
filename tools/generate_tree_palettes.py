"""Recolor the original trees for the island's habitats."""
from generate_art import OUT
import struct
import zlib

original = ["204e42","204b42","284e3e","326b4d","32684e","3b704a",
            "478454","46805a","538654","60965c","599263","719e60"]
palettes = {
    "amber": ["603c32","603c32","67412c","894b31","86492f","965a32",
              "a86536","a35d32","b67a3c","d18b45","c58042","e0a356"],
    "mist": ["294a52","294a52","304950","365e65","365e66","3d6970",
             "42747a","42767a","50868a","639b99","5c9395","79aaa3"],
    "stone": ["384a3e","384a3e","414b3a","4a6047","4a6047","536849",
              "60764e","607650","71865a","83996a","819563","9aac79"],
}

def read(path):
    data=path.read_bytes()
    offset,compressed=8,bytearray()
    while offset<len(data):
        size=struct.unpack_from(">I",data,offset)[0]
        kind,body=data[offset+4:offset+8],data[offset+8:offset+8+size]
        if kind==b"IHDR": w,h=struct.unpack_from(">II",body)
        if kind==b"IDAT": compressed.extend(body)
        offset+=size+12
    raw=zlib.decompress(compressed)
    stride=w*4
    pixels=bytearray()
    for y in range(h):
        row=raw[y*(stride+1):(y+1)*(stride+1)]
        if row[0]!=0: raise ValueError("Expected unfiltered generated PNG")
        pixels.extend(row[1:])
    return w,h,pixels

def save(path,w,h,pixels):
    def chunk(t,d):
        return struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d)&0xffffffff)
    raw=b"".join(b"\0"+pixels[y*w*4:(y+1)*w*4] for y in range(h))
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",w,h,8,6,0,0,0))+
                     chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b""))

for name,colors in palettes.items():
    mapping={bytes.fromhex(a):bytes.fromhex(b) for a,b in zip(original,colors)}
    for variant in range(3):
        w,h,pixels=read(OUT/("tree%d.png"%variant))
        for i in range(0,len(pixels),4):
            replacement=mapping.get(bytes(pixels[i:i+3]))
            if replacement: pixels[i:i+3]=replacement
        save(OUT/("%s_tree%d.png"%(name,variant)),w,h,pixels)
