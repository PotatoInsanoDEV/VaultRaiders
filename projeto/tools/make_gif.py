# Builds a GIF from 24-bit BMP frames using only the standard library.
import glob, struct, sys

def read_bmp(path):
    data = open(path, 'rb').read()
    offset = struct.unpack_from('<I', data, 10)[0]
    w, h = struct.unpack_from('<ii', data, 18)
    stride = (w * 3 + 3) & ~3
    pixels = []
    for y in range(abs(h)):
        row = offset + stride * (abs(h) - 1 - y if h > 0 else y)
        line = data[row:row + w * 3]
        pixels += zip(line[2::3], line[1::3], line[0::3])
    return w, abs(h), pixels

def median_cut(pixels, count=256):
    boxes = [pixels]
    while len(boxes) < count:
        def score(box):
            return max(max(c) - min(c) for c in zip(*box)) * len(box) ** 0.5 if len(box) > 1 else 0
        scores = [score(b) for b in boxes]
        best = max(range(len(boxes)), key=scores.__getitem__)
        if scores[best] == 0:
            break
        box = boxes.pop(best)
        spans = [max(c) - min(c) for c in zip(*box)]
        axis = spans.index(max(spans))
        box.sort(key=lambda p: p[axis])
        boxes += [box[:len(box) // 2], box[len(box) // 2:]]
    palette = [tuple(sum(c) // len(b) for c in zip(*b)) for b in boxes]
    return palette + [(0, 0, 0)] * (256 - len(palette))

def lzw(indices):
    out, bits, nbits = bytearray(), 0, 0
    table, size, nxt = {}, 9, 258
    def emit(code):
        nonlocal bits, nbits
        bits |= code << nbits
        nbits += size
        while nbits >= 8:
            out.append(bits & 255)
            bits >>= 8
            nbits -= 8
    emit(256)
    prefix = indices[0]
    for value in indices[1:]:
        key = (prefix, value)
        if key in table:
            prefix = table[key]
            continue
        emit(prefix)
        table[key] = nxt
        if nxt == (1 << size) and size < 12:
            size += 1
        nxt += 1
        if nxt >= 4095:
            emit(256)
            table, size, nxt = {}, 9, 258
        prefix = value
    emit(prefix)
    emit(257)
    if nbits:
        out.append(bits & 255)
    return out

frames = [read_bmp(p) for p in sorted(glob.glob(sys.argv[1] + '/f*.bmp'))]
w, h = frames[0][0], frames[0][1]
palette = median_cut([p for f in frames for p in f[2][::101]])
cache = {}
def nearest(p):
    key = (p[0] >> 2, p[1] >> 2, p[2] >> 2)
    if key not in cache:
        cache[key] = min(range(256), key=lambda i: sum((a - b) ** 2 for a, b in zip(palette[i], p)))
    return cache[key]

gif = bytearray(b'GIF89a') + struct.pack('<HHBBB', w, h, 0xF7, 0, 0)
gif += bytes(c for p in palette for c in p)
gif += b'\x21\xff\x0bNETSCAPE2.0\x03\x01\x00\x00\x00'
for _, _, pixels in frames:
    gif += b'\x21\xf9\x04\x04' + struct.pack('<H', int(sys.argv[3]) if len(sys.argv) > 3 else 25) + b'\x00\x00'
    gif += b'\x2c' + struct.pack('<HHHHB', 0, 0, w, h, 0) + b'\x08'
    data = lzw([nearest(p) for p in pixels])
    for i in range(0, len(data), 255):
        chunk = data[i:i + 255]
        gif += bytes([len(chunk)]) + chunk
    gif += b'\x00'
gif += b'\x3b'
open(sys.argv[2], 'wb').write(gif)
print(len(frames), 'frames', len(gif), 'bytes')
