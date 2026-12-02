enum NotificationKind { poster, proof, withdrawal, campaign, referral, system }

class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.date,
    this.kind = NotificationKind.system,
    this.read = false,
  });

  final String id;
  final String title;
  final String body;
  final DateTime date;
  final NotificationKind kind;
  bool read;

  String get emoji => switch (kind) {
        NotificationKind.poster => '🖼️',
        NotificationKind.proof => '✅',
        NotificationKind.withdrawal => '💸',
        NotificationKind.campaign => '📣',
        NotificationKind.referral => '🤝',
        NotificationKind.system => '🔔',
      };
}
