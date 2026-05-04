// Клас на героя – Лъчник, Воин или Мъдрец
class HeroClass {
  final String id;
  final String name;
  final String description;
  final String emoji;
  final int speedStars;    // 1-4
  final int defenseStars;  // 1-4
  final int wisdomStars;   // 1-4
  final String epochName;

  const HeroClass({
    required this.id,
    required this.name,
    required this.description,
    required this.emoji,
    required this.speedStars,
    required this.defenseStars,
    required this.wisdomStars,
    required this.epochName,
  });

  // Всички налични класове герои
  static const List<HeroClass> all = [
    HeroClass(
      id: 'archer',
      name: 'Стрелецът',
      description: 'Бърз и прецизен тракийски воин, пазител на свещените гробници. '
          'Майстор на лъка и познавач на древните ритуали.',
      emoji: '🏹',
      speedStars: 4,
      defenseStars: 2,
      wisdomStars: 3,
      epochName: 'Тракийска епоха',
    ),
    HeroClass(
      id: 'warrior',
      name: 'Конникът',
      description: 'Безстрашен прабългарски воин, израсъл в степите. '
          'Силен защитник на Аспаруховото ханство.',
      emoji: '⚔️',
      speedStars: 2,
      defenseStars: 4,
      wisdomStars: 3,
      epochName: 'Прабългарска епоха',
    ),
    HeroClass(
      id: 'sage',
      name: 'Мъдрецът',
      description: 'Учен книжовник от Търновската школа, пазител на знанието '
          'и хронист на Средновековна България.',
      emoji: '📚',
      speedStars: 2,
      defenseStars: 2,
      wisdomStars: 4,
      epochName: 'Средновековна епоха',
    ),
  ];
}
