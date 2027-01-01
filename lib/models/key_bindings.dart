import 'dart:convert';

import 'package:flutter/services.dart';

/// Rebindable reader keys, stored as LogicalKeyboardKey.keyId values.
class KeyBindings {
  const KeyBindings({
    this.nextPage = 0x00100000303, // arrowRight fallback, replaced below
    this.prevPage = 0x00100000302,
    this.scrollDown = 0x00100000301,
    this.scrollUp = 0x00100000300,
    this.home = 0x00100000024,
    this.end = 0x00100000023,
    this.back = 0x0010000001b,
  });

  final int nextPage;
  final int prevPage;
  final int scrollDown;
  final int scrollUp;
  final int home;
  final int end;
  final int back;

  factory KeyBindings.defaults() => KeyBindings(
        nextPage: LogicalKeyboardKey.arrowRight.keyId,
        prevPage: LogicalKeyboardKey.arrowLeft.keyId,
        scrollDown: LogicalKeyboardKey.arrowDown.keyId,
        scrollUp: LogicalKeyboardKey.arrowUp.keyId,
        home: LogicalKeyboardKey.home.keyId,
        end: LogicalKeyboardKey.end.keyId,
        back: LogicalKeyboardKey.escape.keyId,
      );

  KeyBindings copyWith({
    int? nextPage,
    int? prevPage,
    int? scrollDown,
    int? scrollUp,
    int? home,
    int? end,
    int? back,
  }) =>
      KeyBindings(
        nextPage: nextPage ?? this.nextPage,
        prevPage: prevPage ?? this.prevPage,
        scrollDown: scrollDown ?? this.scrollDown,
        scrollUp: scrollUp ?? this.scrollUp,
        home: home ?? this.home,
        end: end ?? this.end,
        back: back ?? this.back,
      );

  String encode() => jsonEncode({
        'nextPage': nextPage,
        'prevPage': prevPage,
        'scrollDown': scrollDown,
        'scrollUp': scrollUp,
        'home': home,
        'end': end,
        'back': back,
      });

  factory KeyBindings.decode(String? raw) {
    if (raw == null || raw.isEmpty) return KeyBindings.defaults();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final d = KeyBindings.defaults();
      return KeyBindings(
        nextPage: map['nextPage'] as int? ?? d.nextPage,
        prevPage: map['prevPage'] as int? ?? d.prevPage,
        scrollDown: map['scrollDown'] as int? ?? d.scrollDown,
        scrollUp: map['scrollUp'] as int? ?? d.scrollUp,
        home: map['home'] as int? ?? d.home,
        end: map['end'] as int? ?? d.end,
        back: map['back'] as int? ?? d.back,
      );
    } catch (_) {
      return KeyBindings.defaults();
    }
  }

  static String labelOf(int keyId) {
    final key = LogicalKeyboardKey.findKeyByKeyId(keyId);
    if (key == null) return 'Key $keyId';
    return key.keyLabel.isEmpty ? key.debugName ?? 'Key $keyId' : key.keyLabel;
  }
}
