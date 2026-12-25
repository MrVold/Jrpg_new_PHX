"""Recolor the original trees for the island's habitats."""
from generate_art import OUT
from pack_png import decode, encode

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

for name,colors in palettes.items():
    mapping={bytes.fromhex(a):bytes.fromhex(b) for a,b in zip(original,colors)}
    for variant in range(3):
        w,h,pixels=decode((OUT/("tree%d.png"%variant)).read_bytes())
        for i in range(0,len(pixels),4):
            replacement=mapping.get(bytes(pixels[i:i+3]))
            if replacement: pixels[i:i+3]=replacement
        (OUT/("%s_tree%d.png"%(name,variant))).write_bytes(encode(w,h,pixels))
