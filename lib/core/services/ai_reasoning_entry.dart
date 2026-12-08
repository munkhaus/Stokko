/// Timestamped transparent step emitted by Stokko's on-device strategy engine.
class AiReasoningEntry {
  const AiReasoningEntry({
    required this.timestampUtc,
    required this.category,
    required this.messageDa,
    required this.messageEn,
  });

  final DateTime timestampUtc;

  /// 'fetch', 'analysis', 'trade', 'guardrail', or 'pause'
  final String category;
  final String messageDa;
  final String messageEn;
}
