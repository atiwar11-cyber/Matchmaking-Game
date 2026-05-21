import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load leaderboard scores from persistent storage
  await LeaderboardStore.init();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  runApp(const MatchMakingApp());
}

class MatchMakingApp extends StatelessWidget {
  const MatchMakingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Football Match Master',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E7D32),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF1F8E9),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
        ),
      ),
      home: const WelcomePage(),
    );
  }
}

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  void _navigateToTips(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const InstructionsPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 800),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _PageShell(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.sports_soccer,
            size: 100,
            color: Color(0xFF2E7D32),
          ),
          const SizedBox(height: 16),
          Text(
            'FOOTBALL MATCH MASTER',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: const Color(0xFF1B5E20),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'The Ultimate Memory Challenge',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: const Color(0xFF388E3C),
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: () => _navigateToTips(context),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.play_arrow),
                SizedBox(width: 8),
                Text(
                  'START MATCHING',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LeaderboardPage(),
                ),
              );
            },
            icon: const Icon(Icons.leaderboard),
            label: const Text('LEADERBOARD'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}



class InstructionsPage extends StatelessWidget {
  const InstructionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _PageShell(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'GAME TIPS',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: const Color(0xFF1B5E20),
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 24),
          const _TipRow(
            icon: Icons.touch_app,
            text: 'Tap two cards to reveal the footballers.',
          ),
          const _TipRow(
            icon: Icons.compare_arrows,
            text: 'If the footballers match, the pair stays open.',
          ),
          const _TipRow(
            icon: Icons.timer,
            text: 'Score higher by finishing faster with fewer tries.',
          ),
          const _TipRow(
            icon: Icons.visibility,
            text: 'Use peek for help, but the timer keeps running!',
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => const GamePage(),
                ),
              );
            },
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            icon: const Icon(Icons.check),
            label: const Text('READY TO PLAY'),
          ),
        ],
      ),
    );
  }
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  static const int _pairCount = 8;
  static const int _peekSeconds = 2;

  static const List<Footballer> _footballers = [
    Footballer('Messi', 'assets/cards/footballer_0.png'),
    Footballer('Ronaldo', 'assets/cards/footballer_1.png'),
    Footballer('Mbappe', 'assets/cards/footballer_2.png'),
    Footballer('Neymar', 'assets/cards/footballer_3.png'),
    Footballer('Salah', 'assets/cards/footballer_4.png'),
    Footballer('Haaland', 'assets/cards/footballer_5.png'),
    Footballer('Bellingham', 'assets/cards/footballer_6.png'),
    Footballer('Vinicius', 'assets/cards/footballer_7.png'),
  ];

  final Random _random = Random();
  late List<GameCard> _cards;
  Timer? _gameTimer;
  int? _firstSelectedIndex;
  int _secondsElapsed = 0;
  int _tries = 0;
  int _matches = 0;
  bool _busy = false;
  bool _timerStarted = false;

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    super.dispose();
  }

  void _startNewGame() {
    _gameTimer?.cancel();
    final generatedCards = <GameCard>[];

    for (var index = 0; index < _pairCount; index++) {
      generatedCards
        ..add(GameCard(pairId: index, footballer: _footballers[index]))
        ..add(GameCard(pairId: index, footballer: _footballers[index]));
    }

    setState(() {
      _cards = generatedCards..shuffle(_random);
      _firstSelectedIndex = null;
      _secondsElapsed = 0;
      _tries = 0;
      _matches = 0;
      _busy = false;
      _timerStarted = false;
    });
  }

  void _startTimerIfNeeded() {
    if (_timerStarted) return;
    _timerStarted = true;
    _gameTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _secondsElapsed++);
    });
  }

  Future<void> _selectCard(int index) async {
    if (_busy || _cards[index].isFaceUp || _cards[index].isMatched) return;

    _startTimerIfNeeded();

    setState(() {
      _cards[index] = _cards[index].copyWith(isFaceUp: true);
    });

    if (_firstSelectedIndex == null) {
      _firstSelectedIndex = index;
      return;
    }

    final firstIndex = _firstSelectedIndex!;
    final firstCard = _cards[firstIndex];
    final secondCard = _cards[index];

    setState(() {
      _tries++;
      _busy = true;
    });

    await Future<void>.delayed(const Duration(milliseconds: 650));

    if (!mounted) return;

    if (firstCard.pairId == secondCard.pairId) {
      setState(() {
        _cards[firstIndex] = firstCard.copyWith(isMatched: true);
        _cards[index] = secondCard.copyWith(isMatched: true);
        _matches++;
        _busy = false;
        _firstSelectedIndex = null;
      });

      if (_matches == _pairCount) {
        _finishGame();
      }
    } else {
      setState(() {
        _cards[firstIndex] = firstCard.copyWith(isFaceUp: false);
        _cards[index] = secondCard.copyWith(isFaceUp: false);
        _busy = false;
        _firstSelectedIndex = null;
      });
    }
  }

  Future<void> _peekAtCards() async {
    if (_busy || _matches == _pairCount) return;
    _startTimerIfNeeded();

    setState(() {
      _busy = true;
      _firstSelectedIndex = null;
      _cards = [
        for (final card in _cards)
          card.isMatched ? card : card.copyWith(isFaceUp: true),
      ];
    });

    await Future<void>.delayed(const Duration(seconds: _peekSeconds));

    if (!mounted) return;

    setState(() {
      _cards = [
        for (final card in _cards)
          card.isMatched ? card : card.copyWith(isFaceUp: false),
      ];
      _busy = false;
    });
  }

  void _finishGame() {
    _gameTimer?.cancel();
    final score = _calculateScore();
    LeaderboardStore.add(
      ScoreEntry(
        score: score,
        seconds: _secondsElapsed,
        tries: _tries,
        playedAt: DateTime.now(),
      ),
    );
    _showGameOverDialog(score);
  }

  void _showGameOverDialog(int score) {
    showDialog<void>(
      barrierDismissible: false,
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('MATCH COMPLETE!'),
        content: Text(
          'Score: $score\nTries: $_tries\nTime: ${_formatTime(_secondsElapsed)}',
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const WelcomePage()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.home),
            label: const Text('Home'),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              _startNewGame();
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LeaderboardPage(),
                ),
              );
            },
            icon: const Icon(Icons.leaderboard),
            label: const Text('Leaderboard'),
          ),
        ],
      ),
    );
  }

  int _calculateScore() {
    final perfectBonus = _tries == _pairCount ? 100 : 0;
    final triesPenalty = max(0, _tries - _pairCount) * 15;
    final timePenalty = _secondsElapsed * 3;
    return max(50, 1200 + perfectBonus - triesPenalty - timePenalty);
  }

  String _formatTime(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainingSeconds = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainingSeconds';
  }

  @override
  Widget build(BuildContext context) {
    final score = _calculateScore();

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wideLayout = constraints.maxWidth >= 820;
            final panel = _GamePanel(
              tries: _tries,
              matches: _matches,
              score: score,
              elapsedTime: _formatTime(_secondsElapsed),
              onNewGame: _startNewGame,
              onPeek: _peekAtCards,
              onLeaderboard: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LeaderboardPage(),
                  ),
                );
              },
            );

            final content = wideLayout
                ? Row(
                    children: [
                      SizedBox(width: 320, child: panel),
                      const SizedBox(width: 24),
                      Expanded(child: _buildBoard()),
                    ],
                  )
                : Column(
                    children: [
                      panel,
                      const SizedBox(height: 12),
                      Expanded(child: _buildBoard()),
                    ],
                  );

            return Padding(
              padding: const EdgeInsets.all(12),
              child: content,
            );
          },
        ),
      ),
    );
  }

  Widget _buildBoard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boardSize = min(
          min(constraints.maxWidth, constraints.maxHeight),
          600.0,
        );

        return Center(
          child: SizedBox.square(
            dimension: boardSize,
            child: GridView.builder(
              itemCount: _cards.length,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemBuilder: (context, index) {
                return _GameCardTile(
                  card: _cards[index],
                  index: index,
                  onTap: () => _selectCard(index),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  @override
  Widget build(BuildContext context) {
    final scores = LeaderboardStore.scores;

    return _PageShell(
      maxWidth: 760,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton.filledTonal(
                tooltip: 'Home',
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute<void>(
                      builder: (_) => const WelcomePage(),
                    ),
                    (_) => false,
                  );
                },
                icon: const Icon(Icons.home),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'TOP SCORES',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: const Color(0xFF1B5E20),
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(builder: (_) => const GamePage()),
                  );
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('PLAY'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          if (scores.isEmpty)
            const Expanded(
              child: Center(
                child: Text('No scores yet. Play to enter the hall of fame!'),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: scores.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final entry = scores[index];
                  return _ScoreTile(rank: index + 1, entry: entry);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _PageShell extends StatelessWidget {
  const _PageShell({required this.child, this.maxWidth = 520});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  const _TipRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF2E7D32)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class _GamePanel extends StatelessWidget {
  const _GamePanel({
    required this.tries,
    required this.matches,
    required this.score,
    required this.elapsedTime,
    required this.onNewGame,
    required this.onPeek,
    required this.onLeaderboard,
  });

  final int tries;
  final int matches;
  final int score;
  final String elapsedTime;
  final VoidCallback onNewGame;
  final VoidCallback onPeek;
  final VoidCallback onLeaderboard;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isMobile = MediaQuery.of(context).size.width < 820;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'MATCH MASTER',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                if (isMobile)
                  Row(
                    children: [
                      IconButton(
                        onPressed: onNewGame,
                        icon: const Icon(Icons.refresh),
                        tooltip: 'New Game',
                      ),
                      IconButton(
                        onPressed: onPeek,
                        icon: const Icon(Icons.visibility),
                        tooltip: 'Peek',
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StatTile(label: 'TRIES', value: '$tries'),
                _StatTile(label: 'PAIRS', value: '$matches/8'),
                _StatTile(label: 'TIME', value: elapsedTime),
                _StatTile(label: 'SCORE', value: '$score'),
              ],
            ),
            if (!isMobile) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onNewGame,
                      icon: const Icon(Icons.refresh),
                      label: const Text('New game'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: onPeek,
                    icon: const Icon(Icons.visibility),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: onLeaderboard,
                    icon: const Icon(Icons.leaderboard),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.of(context).size.width - 60) / 2;
    final constrainedWidth = width > 140 ? 140.0 : width;

    return SizedBox(
      width: constrainedWidth,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFF1F8E9),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFC8E6C9)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: const Color(0xFF2E7D32),
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GameCardTile extends StatelessWidget {
  const _GameCardTile({
    required this.card,
    required this.index,
    required this.onTap,
  });

  final GameCard card;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final showFace = card.isFaceUp || card.isMatched;

    return Semantics(
      button: true,
      label: showFace ? card.footballer.name : 'Hidden footballer card',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: showFace ? 0.05 : 0.12),
                blurRadius: showFace ? 8 : 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) {
                return ScaleTransition(
                  scale: Tween<double>(begin: 0.9, end: 1).animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: Image.asset(
                showFace
                    ? card.footballer.assetPath
                    : 'assets/cards/card_back.png',
                key: ValueKey('$index-$showFace-${card.isMatched}'),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreTile extends StatelessWidget {
  const _ScoreTile({required this.rank, required this.entry});

  final int rank;
  final ScoreEntry entry;

  @override
  Widget build(BuildContext context) {
    final isFirst = rank == 1;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isFirst ? const Color(0xFFFFF9C4) : const Color(0xFFF1F8E9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFirst ? const Color(0xFFFBC02D) : const Color(0xFFC8E6C9),
          width: isFirst ? 2 : 1,
        ),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isFirst ? const Color(0xFFFBC02D) : const Color(0xFF2E7D32),
          foregroundColor: Colors.white,
          child: Text('$rank', style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        title: Text(
          '${entry.score} pts',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: Text(
          '${entry.tries} tries • ${_formatScoreTime(entry.seconds)}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Text(
          _formatPlayedAt(entry.playedAt),
          style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
        ),
      ),
    );
  }

  String _formatScoreTime(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainingSeconds = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainingSeconds';
  }

  String _formatPlayedAt(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

class Footballer {
  const Footballer(this.name, this.assetPath);

  final String name;
  final String assetPath;
}

class GameCard {
  const GameCard({
    required this.pairId,
    required this.footballer,
    this.isFaceUp = false,
    this.isMatched = false,
  });

  final int pairId;
  final Footballer footballer;
  final bool isFaceUp;
  final bool isMatched;

  GameCard copyWith({
    bool? isFaceUp,
    bool? isMatched,
  }) {
    return GameCard(
      pairId: pairId,
      footballer: footballer,
      isFaceUp: isFaceUp ?? this.isFaceUp,
      isMatched: isMatched ?? this.isMatched,
    );
  }
}

class ScoreEntry {
  const ScoreEntry({
    required this.score,
    required this.seconds,
    required this.tries,
    required this.playedAt,
  });

  final int score;
  final int seconds;
  final int tries;
  final DateTime playedAt;

  Map<String, dynamic> toJson() => {
        'score': score,
        'seconds': seconds,
        'tries': tries,
        'playedAt': playedAt.toIso8601String(),
      };

  factory ScoreEntry.fromJson(Map<String, dynamic> json) => ScoreEntry(
        score: json['score'] as int,
        seconds: json['seconds'] as int,
        tries: json['tries'] as int,
        playedAt: DateTime.parse(json['playedAt'] as String),
      );
}

class LeaderboardStore {
  static const String _storageKey = 'football_scores';
  static final List<ScoreEntry> _scores = [];

  static List<ScoreEntry> get scores => List.unmodifiable(_scores);

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_storageKey);
    if (data != null) {
      final List<dynamic> jsonList = jsonDecode(data) as List<dynamic>;
      _scores.clear();
      _scores.addAll(
        jsonList.map((e) => ScoreEntry.fromJson(e as Map<String, dynamic>)),
      );
    }
  }

  static Future<void> add(ScoreEntry entry) async {
    _scores.add(entry);
    _scores.sort((a, b) {
      final scoreCompare = b.score.compareTo(a.score);
      if (scoreCompare != 0) return scoreCompare;
      final timeCompare = a.seconds.compareTo(b.seconds);
      if (timeCompare != 0) return timeCompare;
      return a.tries.compareTo(b.tries);
    });

    // Keep top 50 scores for better performance
    if (_scores.length > 50) {
      _scores.removeRange(50, _scores.length);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_scores));
  }
}
