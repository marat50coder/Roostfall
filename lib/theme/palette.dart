import 'package:flutter/material.dart';

/// Colours sampled straight from the reference capture of the original slot.
class Palette {
  /// Page backdrop behind the header and the control deck.
  static const page = Color(0xFF2B2B2B);

  /// Top bar that carries the logo, the balance pill and the burger.
  static const bar = Color(0xFF3A3A3A);

  /// Balance pill and every raised control inside the deck.
  static const slot = Color(0xFF4B4B4B);

  /// Slightly brighter chip used for MIN / MAX and selected presets.
  static const slotUp = Color(0xFF5A5A5A);

  /// Rounded container that holds the whole control deck.
  static const deck = Color(0xFF393939);

  /// Asphalt tone of the road strip.
  static const asphalt = Color(0xFF66625F);

  static const go = Color(0xFF35BC53);
  static const goDeep = Color(0xFF23913C);
  static const cash = Color(0xFFFDC942);
  static const cashDeep = Color(0xFFD9A521);

  static const tag = Color(0xFF374976);
  static const tagEdge = Color(0xFF8990A2);

  static const ink = Color(0xFFCAC8CB);
  static const muted = Color(0xFF9A9A9A);
  static const win = Color(0xFF3CD46A);
  static const winFill = Color(0xFF51765A);
  static const winEdge = Color(0xFF5FD063);
  static const winPill = Color(0xFFFAFF33);
  static const winPillText = Color(0xFF2E2E2E);
  static const danger = Color(0xFFE53935);
  static const night = Color(0xFF141414);

  // Legacy aliases kept so older screens keep compiling.
  static const panel = deck;
  static const panelDeep = page;
  static const lane = slot;
  static const cream = Color(0xFFF4F4F4);
}
