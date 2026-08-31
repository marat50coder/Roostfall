import 'dart:convert';
import 'dart:typed_data';

/// Splitmix-fold + xorshift64* stream with a salt-and-index mixer.
///
/// Shape is intentionally unlike the template families (position-xor,
/// FNV-LCG, RC4-KSA). Salt and stream length are unique to this build.
const List<int> _grain = <int>[
  0xA3, 0x17, 0xE8, 0x4C, 0x91, 0x2B, 0xD6, 0x70,
  0x5F, 0xC2, 0x0E, 0x88, 0x3A, 0xB4, 0x66, 0x19,
  0xF0, 0x47,
];

const int _lane = 31;

int _clip64(int n) => n & 0xFFFFFFFFFFFFFFFF;

int _splitmix(int z) {
  z = _clip64(z + 0x9E3779B97F4A7C15);
  z = _clip64((z ^ (z >> 30)) * 0xBF58476D1CE4E5B9);
  z = _clip64((z ^ (z >> 27)) * 0x94D049BB133111EB);
  return z ^ (z >> 31);
}

Uint8List _weave() {
  int seed = 0xC0FFEE4242A11CE;
  for (int i = 0; i < _grain.length; i++) {
    seed = _splitmix(seed ^ _clip64(_grain[i] << ((i % 7) + 1)));
  }
  int x = seed == 0 ? 0xA5A5A5A5A5A5A5A5 : seed;
  final Uint8List tape = Uint8List(_lane);
  for (int i = 0; i < _lane; i++) {
    x ^= x >> 12;
    x = _clip64(x);
    x ^= _clip64(x << 25);
    x ^= x >> 27;
    x = _clip64(x);
    final int mixed = _clip64(x * 0x2545F4914F6CDD1D);
    tape[i] = (mixed >> 32) & 0xFF;
  }
  return tape;
}

final Uint8List _tape = _weave();

int _mixIndex(int i) {
  final int spun = (i * 0x45D9F3B + 0x27D4EB2D) & 0xFFFFFFFF;
  return ((spun >> 16) ^ _grain[i % _grain.length]) & 0xFF;
}

/// Decode a packed array. Empty input yields an empty string.
String unveil(List<int> packed) {
  if (packed.isEmpty) return '';
  final Uint8List out = Uint8List(packed.length);
  for (int i = 0; i < packed.length; i++) {
    out[i] = (packed[i] ^ _tape[i % _lane] ^ _mixIndex(i)) & 0xFF;
  }
  return utf8.decode(out);
}

/// Encode helper used only by the local packer. Same mixer as [unveil].
List<int> veil(String plain) {
  if (plain.isEmpty) return const <int>[];
  final List<int> raw = utf8.encode(plain);
  final List<int> out = List<int>.filled(raw.length, 0);
  for (int i = 0; i < raw.length; i++) {
    out[i] = (raw[i] ^ _tape[i % _lane] ^ _mixIndex(i)) & 0xFF;
  }
  return out;
}
