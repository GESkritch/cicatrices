"""Parte el .exe en trozos (motor, cada archivo del juego y el índice) y apunta la huella de cada uno.
El actualizador baja solo los trozos que no tiene. Uso: python tools/manifiesto.py build/X/Cicatrices.exe"""
import hashlib, json, os, struct, sys


def cuts(data):
    size, magic = struct.unpack('<Q4s', data[-12:])
    assert magic == b'GDPC', 'el .exe no lleva el juego dentro'
    start = len(data) - 12 - size
    assert data[start:start + 4] == b'GDPC'
    version, = struct.unpack_from('<I', data, start + 4)
    flags, base = struct.unpack_from('<IQ', data, start + 20)
    at = start + 32
    if version >= 3:
        directory, = struct.unpack_from('<Q', data, at)
        at = start + directory
    else:
        at += 16 * 4
    if flags & 2:
        base += start
    points = {0, start, at, len(data)}
    count, = struct.unpack_from('<I', data, at)
    at += 4
    for _ in range(count):
        length, = struct.unpack_from('<I', data, at)
        at += 4 + length
        offset, length = struct.unpack_from('<QQ', data, at)
        at += 8 + 8 + 16 + 4
        points |= {base + offset, base + offset + length}
    # El motor es un solo bloque enorme: se parte para que un cambio pequeño en él no obligue a bajarlo entero.
    points |= set(range(0, start, 262144))
    return sorted(p for p in points if 0 <= p <= len(data))


def manifest(path):
    data = open(path, 'rb').read()
    points = cuts(data)
    parts = [[hashlib.sha256(data[a:b]).hexdigest(), a, b - a] for a, b in zip(points, points[1:])]
    return {'size': len(data), 'sha256': hashlib.sha256(data).hexdigest(), 'parts': parts}


if __name__ == '__main__':
    out = os.path.join(os.path.dirname(sys.argv[1]), 'manifest.json')
    made = manifest(sys.argv[1])
    json.dump(made, open(out, 'w'), separators=(',', ':'))
    print(out, len(made['parts']), 'trozos')
    if len(sys.argv) > 2:  # cuánto habría que bajar viniendo de otra versión
        have = {p[0] for p in manifest(sys.argv[2])['parts']}
        print('habría que bajar %.2f MB de %.1f' % (sum(p[2] for p in made['parts'] if p[0] not in have) / 1e6, made['size'] / 1e6))
