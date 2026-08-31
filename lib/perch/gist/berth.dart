enum PathTrace {
  idle,
  harbor,
  yard;

  String get stamp => switch (this) {
        PathTrace.idle => 'idle',
        PathTrace.harbor => 'harbor',
        PathTrace.yard => 'yard',
      };

  static PathTrace fromStamp(String? raw) => switch (raw) {
        'harbor' => PathTrace.harbor,
        'yard' => PathTrace.yard,
        _ => PathTrace.idle,
      };
}

class Ruling {
  const Ruling({
    required this.passed,
    this.href,
    this.untilUnix,
    this.blurb,
  });

  factory Ruling.fromMap(Map<String, dynamic> map) {
    final dynamic rawUntil = map['expires'];
    return Ruling(
      passed: map['ok'] == true,
      href: map['url'] is String ? map['url'] as String : null,
      untilUnix: rawUntil is num
          ? rawUntil.toInt()
          : int.tryParse(rawUntil?.toString() ?? ''),
      blurb: map['message']?.toString(),
    );
  }

  factory Ruling.closed(String blurb) =>
      Ruling(passed: false, blurb: blurb);

  final bool passed;
  final String? href;
  final int? untilUnix;
  final String? blurb;

  bool get hasHref => passed && href != null && href!.isNotEmpty;
}

sealed class Berth {
  const Berth();
}

final class YardBerth extends Berth {
  const YardBerth();
}

final class HarborBerth extends Berth {
  const HarborBerth(this.href, {this.fromFrost = false});

  final String href;
  final bool fromFrost;
}

final class MuteBerth extends Berth {
  const MuteBerth({required this.backToYard});

  final bool backToYard;
}
