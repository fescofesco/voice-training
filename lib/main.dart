import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

void main() => runApp(const VoiceTrainerApp());

// ── Theme tokens ──────────────────────────────────────────────────────────────
const _amber = Color(0xFFc98b18);
const _amberDim = Color(0xFF7a5510);
const _bg = Color(0xFF0d1017);
const _card = Color(0xFF151c2c);
const _card2 = Color(0xFF1c2438);
const _textMain = Color(0xFFdcd7cb);
const _textDim = Color(0xFF8a8480);
const _border = Color(0xFF2a3448);
const _ok = Color(0xFF4a9060);
const _warn = Color(0xFFb06030);

// ── Exercise model ────────────────────────────────────────────────────────────
enum ExType { timer, speak }

class Exercise {
  final ExType type;
  final String label;
  final String title;
  final String instruction;
  final int? duration;
  final String? prompt;
  final String locale; // speech recognition locale
  const Exercise({
    required this.type,
    required this.label,
    required this.title,
    required this.instruction,
    this.duration,
    this.prompt,
    this.locale = 'en_US',
  });
}

// ── Fixed exercises (always in session) ───────────────────────────────────────
const _warmup = [
  Exercise(
    type: ExType.timer,
    label: 'Atemübung',
    title: 'Zwerchfellatmung',
    instruction:
        '4 Sek. einatmen, 4 halten, 8 ausatmen. Hand auf den Bauch — er soll sich heben, nicht die Brust.',
    duration: 60,
  ),
  Exercise(
    type: ExType.timer,
    label: 'Resonanz',
    title: 'Brustkorb-Summen',
    instruction:
        'Lippen geschlossen, tiefer Ton. Hand auf das Brustbein — die Vibration spüren. Dieses Summen ist dein Resonanzkörper.',
    duration: 30,
  ),
  Exercise(
    type: ExType.speak,
    label: 'Resonanz',
    title: 'Tiefe Vokale',
    instruction:
        'Jeden Laut langsam und tief sprechen. Mund weit, Kiefer locker. Vibration in der Brust spüren, nicht im Hals.',
    prompt: 'Om boom doom room moon loom zoom om boom doom room moon',
    locale: 'en_US',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Resonanz',
    title: 'Dunkle Sätze',
    instruction:
        'Tief und rund sprechen. Kein Pressen — der Klang kommt aus dem Brustkorb, nicht aus dem Hals.',
    prompt: 'Der dunkle Donner rollt durch das weite Tal und hallt von den Bergwänden wider',
    locale: 'de_DE',
  ),
];

const _projection = [
  Exercise(
    type: ExType.speak,
    label: 'Projektion',
    title: 'Den Raum füllen',
    instruction:
        'Stell dir das Ende eines großen Saals vor. Lautstärke kommt vom Atem, nicht aus dem Hals.',
    prompt: 'Ich spreche mit Kraft und Klarheit und fülle jeden Winkel des Raumes mit meiner Stimme',
    locale: 'de_DE',
  ),
];

const _cooldown = [
  Exercise(
    type: ExType.timer,
    label: 'Cooldown',
    title: 'Sanftes Summen',
    instruction:
        'Weiches, entspanntes Summen. Kiefer und Lippen locker. Das leichte Kribbeln im Gesicht ist ein gutes Zeichen.',
    duration: 20,
  ),
];

// ── Tongue twister pool (4 picked randomly each session) ─────────────────────
const _twisters = [
  // German
  Exercise(
    type: ExType.speak,
    label: 'Zungenbrecher 🇩🇪',
    title: 'Fischers Fritze',
    instruction: 'Langsam starten, dann Tempo steigern. F- und sch-Laute sauber halten.',
    prompt: 'Fischers Fritze fischt frische Fische frische Fische fischt Fischers Fritze Fischers Fritze fischt frische Fische frische Fische fischt Fischers Fritze Fischers Fritze fischt frische Fische frische Fische fischt Fischers Fritze',
    locale: 'de_DE',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Zungenbrecher 🇩🇪',
    title: 'Brautkleid & Blaukraut',
    instruction: 'bl- und br-Kombinationen sind der Knackpunkt. Lippen und Zungenspitze bewusst. 3× hintereinander — erst langsam, dann Tempo steigern.',
    prompt: 'Brautkleid bleibt Brautkleid und Blaukraut bleibt Blaukraut Brautkleid bleibt Brautkleid und Blaukraut bleibt Blaukraut Brautkleid bleibt Brautkleid und Blaukraut bleibt Blaukraut',
    locale: 'de_DE',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Zungenbrecher 🇩🇪',
    title: 'Zwetschgenzweige',
    instruction: 'Z- und sch-Laute wechseln schnell. Ruhig bleiben, jeden Laut formen. 3× hintereinander.',
    prompt: 'Zwischen zwei Zwetschgenzweigen zwitschern zwei Schwalben Zwischen zwei Zwetschgenzweigen zwitschern zwei Schwalben Zwischen zwei Zwetschgenzweigen zwitschern zwei Schwalben',
    locale: 'de_DE',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Zungenbrecher 🇩🇪',
    title: 'Zehn zahme Ziegen',
    instruction: 'Z-Laute am Wortanfang sauber ansetzen. 3× hintereinander.',
    prompt: 'Zehn zahme Ziegen zogen zehn Zentner Zucker zum Zwickauer Zollhaus Zehn zahme Ziegen zogen zehn Zentner Zucker zum Zwickauer Zollhaus Zehn zahme Ziegen zogen zehn Zentner Zucker zum Zwickauer Zollhaus',
    locale: 'de_DE',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Zungenbrecher 🇩🇪',
    title: 'Der Kaplan',
    instruction: 'Plosive p und b klar trennen. Lippen aktiv einsetzen. 3× hintereinander.',
    prompt: 'Der Kaplan klebt Pappplatten Pappplatten klebt der Kaplan Der Kaplan klebt Pappplatten Pappplatten klebt der Kaplan Der Kaplan klebt Pappplatten Pappplatten klebt der Kaplan',
    locale: 'de_DE',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Zungenbrecher 🇩🇪',
    title: 'Hemden raus',
    instruction: 'h-Laute mit Luft ansetzen. Gleichmäßiges Tempo halten. 3× hintereinander.',
    prompt: 'Hinter Hermann Hannes Haus hängen hundert Hemden raus Hinter Hermann Hannes Haus hängen hundert Hemden raus Hinter Hermann Hannes Haus hängen hundert Hemden raus',
    locale: 'de_DE',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Zungenbrecher 🇩🇪',
    title: 'Fliegen fliegen',
    instruction: 'Gleiche Wörter, verschiedene Rollen. Klar und deutlich bleiben. 3× hintereinander.',
    prompt: 'Wenn hinter Fliegen Fliegen fliegen fliegen Fliegen Fliegen nach Wenn hinter Fliegen Fliegen fliegen fliegen Fliegen Fliegen nach Wenn hinter Fliegen Fliegen fliegen fliegen Fliegen Fliegen nach',
    locale: 'de_DE',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Zungenbrecher 🇩🇪',
    title: 'In Ulm',
    instruction: 'Kurz aber tückisch. Jede Silbe ankern, dann Tempo. 3× hintereinander.',
    prompt: 'In Ulm und um Ulm und um Ulm herum In Ulm und um Ulm und um Ulm herum In Ulm und um Ulm und um Ulm herum',
    locale: 'de_DE',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Zungenbrecher 🇩🇪',
    title: 'Schwarze Schafe',
    instruction: 'sch-Laute vorne im Mund formen. Nicht schlucken. 3× hintereinander.',
    prompt: 'Schwarze Schafe schafft schwarze Schäfer schwarze Schäfer schaffen schwarze Schafe Schwarze Schafe schafft schwarze Schäfer schwarze Schäfer schaffen schwarze Schafe Schwarze Schafe schafft schwarze Schäfer schwarze Schäfer schaffen schwarze Schafe',
    locale: 'de_DE',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Zungenbrecher 🇩🇪',
    title: 'Cottbusser Postkutscher',
    instruction: 'Lange Komposita sauber sprechen. Jeden Bestandteil formen. 3× hintereinander.',
    prompt: 'Der Cottbusser Postkutscher putzt den Cottbusser Postkutschkasten Der Cottbusser Postkutscher putzt den Cottbusser Postkutschkasten Der Cottbusser Postkutscher putzt den Cottbusser Postkutschkasten',
    locale: 'de_DE',
  ),
  // English
  Exercise(
    type: ExType.speak,
    label: 'Tongue Twister 🇬🇧',
    title: 'Red Leather',
    instruction: 'Start slow — every syllable crisp. Then faster. 3× in a row.',
    prompt: 'Red leather yellow leather red leather yellow leather Red leather yellow leather red leather yellow leather Red leather yellow leather red leather yellow leather',
    locale: 'en_US',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Tongue Twister 🇬🇧',
    title: 'Unique New York',
    instruction: 'Jaw relaxed, every word clean. 3× in a row.',
    prompt: 'Unique New York unique New York you know you need unique New York Unique New York unique New York you know you need unique New York Unique New York unique New York you know you need unique New York',
    locale: 'en_US',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Tongue Twister 🇬🇧',
    title: 'Peter Piper',
    instruction: 'Pure p-sounds — lips together, then burst. 3× in a row.',
    prompt: 'Peter Piper picked a peck of pickled peppers Peter Piper picked a peck of pickled peppers Peter Piper picked a peck of pickled peppers',
    locale: 'en_US',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Tongue Twister 🇬🇧',
    title: 'She Sells Seashells',
    instruction: 's and sh are different — feel the tongue position shift. 3× in a row.',
    prompt: 'She sells seashells by the seashore the shells she sells are surely seashells She sells seashells by the seashore the shells she sells are surely seashells She sells seashells by the seashore the shells she sells are surely seashells',
    locale: 'en_US',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Tongue Twister 🇬🇧',
    title: 'Betty Botter',
    instruction: 'b and t alternation — crisp stops on every consonant. 3× in a row.',
    prompt: 'Betty Botter bought some butter but the butter was bitter so Betty bought better butter Betty Botter bought some butter but the butter was bitter so Betty bought better butter Betty Botter bought some butter but the butter was bitter so Betty bought better butter',
    locale: 'en_US',
  ),
];

// ── Build session: fixed + 4 random twisters ──────────────────────────────────
List<Exercise> buildSession() {
  final rng = Random();
  final pool = List<Exercise>.from(_twisters)..shuffle(rng);
  return [..._warmup, ...pool.take(4), ..._projection, ..._cooldown];
}

// kept for reference — not used directly
const _exercises = <Exercise>[];

// ── Score model ───────────────────────────────────────────────────────────────
class ExScore {
  final String label;
  final int? pct;
  final bool done;
  ExScore.timer({required this.label, required this.done}) : pct = null;
  ExScore.speak({required this.label, required this.pct}) : done = true;
}

// ── App ───────────────────────────────────────────────────────────────────────
class VoiceTrainerApp extends StatelessWidget {
  const VoiceTrainerApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Voice Trainer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _bg,
        colorScheme: const ColorScheme.dark(primary: _amber, surface: _card),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

// ── Home ──────────────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _streak = 0;
  bool _doneToday = false;

  @override
  void initState() {
    super.initState();
    _loadStreak();
  }

  Future<void> _loadStreak() async {
    final p = await SharedPreferences.getInstance();
    final n = p.getInt('vt_streak') ?? 0;
    final last = p.getString('vt_last') ?? '';
    setState(() {
      _streak = n;
      _doneToday = last == _todayStr();
    });
  }

  String _todayStr() => DateTime.now().toIso8601String().substring(0, 10);

  void _start() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const SessionScreen()))
        .then((_) => _loadStreak());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _StreakBadge(streak: _streak),
                  IconButton(
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                    icon: const Icon(Icons.settings_outlined, color: _textDim),
                  ),
                ],
              ),
              const Spacer(),
              const Text(
                'Voice\nTraining',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w300,
                  color: _textMain,
                  height: 1.1,
                  letterSpacing: -1,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              const Text(
                '7 exercises · breathing, resonance,\narticulation, projection · ~8 min',
                style: TextStyle(fontSize: 15, color: _textDim, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _start,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _amber,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(50)),
                    elevation: 0,
                  ),
                  child: const Text('Begin Session',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 16),
              if (_doneToday)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.check_circle, color: _ok, size: 16),
                    SizedBox(width: 6),
                    Text("Today's session complete",
                        style: TextStyle(
                            color: _ok, fontSize: 13, fontWeight: FontWeight.w500)),
                  ],
                )
              else
                const Text('No session yet today',
                    style: TextStyle(color: _textDim, fontSize: 13)),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Session ───────────────────────────────────────────────────────────────────
class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key});
  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  int _idx = 0;
  final List<ExScore> _scores = [];
  late final List<Exercise> _session = buildSession();

  void _next(ExScore score) {
    _scores.add(score);
    if (_idx + 1 >= _session.length) {
      _finish();
      return;
    }
    setState(() => _idx++);
  }

  Future<void> _finish() async {
    final p = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final last = p.getString('vt_last') ?? '';
    final yesterday = DateTime.now()
        .subtract(const Duration(days: 1))
        .toIso8601String()
        .substring(0, 10);
    int streak = p.getInt('vt_streak') ?? 0;
    if (last != today) {
      streak = (last == yesterday) ? streak + 1 : 1;
      await p.setInt('vt_streak', streak);
      await p.setString('vt_last', today);
    }
    // Sync to habits sheet (fire-and-forget)
    _syncToHabitsSheet(p, today, _scores);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
          builder: (_) => CompleteScreen(scores: _scores, streak: streak)),
    );
  }

  static Future<void> _syncToHabitsSheet(
      SharedPreferences p, String today, List<ExScore> scores) async {
    final url = p.getString('vt_script_url') ?? '';
    if (url.isEmpty) return;
    final person = p.getString('vt_person') ?? 'Felix';
    final speakScores =
        scores.where((s) => s.pct != null).map((s) => s.pct!).toList();
    final avgScore = speakScores.isEmpty
        ? 0
        : (speakScores.reduce((a, b) => a + b) / speakScores.length).round();
    try {
      await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'text/plain'},
        body: jsonEncode({
          'action': 'saveDay',
          'date': today,
          'person': person,
          'habits': {'voice_training': true},
          'voice_training_score': avgScore,
        }),
      );
    } catch (_) {
      // silently ignore — sheet sync is best-effort
    }
  }

  @override
  Widget build(BuildContext context) {
    final ex = _session[_idx];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(current: _idx, total: _session.length),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: ex.type == ExType.timer
                    ? TimerCard(
                        key: ValueKey('t$_idx'),
                        ex: ex,
                        index: _idx,
                        total: _session.length,
                        onDone: (done) =>
                            _next(ExScore.timer(label: ex.title, done: done)))
                    : SpeakCard(
                        key: ValueKey('s$_idx'),
                        ex: ex,
                        index: _idx,
                        total: _session.length,
                        onDone: (pct) =>
                            _next(ExScore.speak(label: ex.title, pct: pct))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Top bar ───────────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  const _TopBar({required this.current, required this.total});
  final int current, total;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 20, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: _textDim),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(total, (i) {
                final c = i < current
                    ? _amber
                    : i == current
                        ? _textDim
                        : _border;
                return Container(
                  width: 7, height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: c),
                );
              }),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

// ── Timer card ────────────────────────────────────────────────────────────────
class TimerCard extends StatefulWidget {
  const TimerCard(
      {super.key, required this.ex, required this.index, required this.total, required this.onDone});
  final Exercise ex;
  final int index;
  final int total;
  final void Function(bool done) onDone;
  @override
  State<TimerCard> createState() => _TimerCardState();
}

class _TimerCardState extends State<TimerCard> {
  Timer? _timer;
  late int _rem;
  bool _started = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _rem = widget.ex.duration!;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() => _started = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_rem <= 1) {
        _timer?.cancel();
        setState(() {
          _rem = 0;
          _finished = true;
        });
      } else {
        setState(() => _rem--);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.ex.duration!;
    final progress = _started ? (_rem / total) : 1.0;

    return _Card(children: [
      _Eyebrow('${widget.index + 1} / ${widget.total} — ${widget.ex.label}'),
      _Title(widget.ex.title),
      _Instr(widget.ex.instruction),
      const SizedBox(height: 4),
      Center(
        child: SizedBox(
          width: 130,
          height: 130,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(130, 130),
                painter: _RingPainter(progress: progress),
              ),
              Text(
                _finished ? '✓' : '$_rem',
                style: const TextStyle(
                  fontSize: 32,
                  color: _textMain,
                  fontWeight: FontWeight.w300,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 4),
      Row(children: [
        Expanded(
          child: _PrimaryBtn(
            label: _finished
                ? 'Continue'
                : (_started ? 'In progress…' : 'Start'),
            onPressed: _finished
                ? () => widget.onDone(true)
                : (_started ? null : _start),
          ),
        ),
        const SizedBox(width: 10),
        _SecondaryBtn(
          label: 'Skip',
          onPressed: () {
            _timer?.cancel();
            widget.onDone(false);
          },
        ),
      ]),
    ]);
  }
}

// ── Ring painter ──────────────────────────────────────────────────────────────
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress});
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2 - 7;
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..color = _border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        -pi / 2,
        2 * pi * progress,
        false,
        Paint()
          ..color = _amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

// ── Speak card ────────────────────────────────────────────────────────────────
class SpeakCard extends StatefulWidget {
  const SpeakCard(
      {super.key, required this.ex, required this.index, required this.total, required this.onDone});
  final Exercise ex;
  final int index;
  final int total;
  final void Function(int pct) onDone;
  @override
  State<SpeakCard> createState() => _SpeakCardState();
}

class _SpeakCardState extends State<SpeakCard> with TickerProviderStateMixin {
  final SpeechToText _stt = SpeechToText();
  bool _sttAvailable = false;
  bool _recording = false;
  int? _score;
  String _heard = '';
  late AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _initStt();
  }

  Future<void> _initStt() async {
    final ok = await _stt.initialize(
      onError: (_) => setState(() => _recording = false),
    );
    if (mounted) setState(() => _sttAvailable = ok);
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    _stt.stop();
    super.dispose();
  }

  Future<void> _toggleRecord() async {
    if (_recording) {
      await _stt.stop();
      setState(() => _recording = false);
    } else {
      setState(() {
        _recording = true;
        _score = null;
        _heard = '';
      });
      await _stt.listen(
        onResult: _onResult,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        localeId: widget.ex.locale,
      );
    }
  }

  void _onResult(SpeechRecognitionResult result) {
    if (!result.finalResult) return;
    if (!mounted) return;
    setState(() {
      _recording = false;
      _heard = result.recognizedWords;
      _score = _overlap(widget.ex.prompt!, _heard);
    });
  }

  int _overlap(String target, String spoken) {
    List<String> norm(String s) => s
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z ]'), '')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();
    final tw = norm(target);
    final sw = norm(spoken);
    if (tw.isEmpty) return 0;
    final bag = <String, int>{};
    for (final w in sw) {
      bag[w] = (bag[w] ?? 0) + 1;
    }
    var hits = 0;
    for (final w in tw) {
      if ((bag[w] ?? 0) > 0) {
        hits++;
        bag[w] = bag[w]! - 1;
      }
    }
    return ((hits / tw.length) * 100).round();
  }

  Color get _scoreColor {
    final s = _score!;
    if (s >= 85) return _ok;
    if (s >= 60) return _amber;
    return _warn;
  }

  String get _scoreMsg {
    final s = _score!;
    if (s >= 85) return 'Excellent — clear and complete!';
    if (s >= 60) return 'Good — focus on precise consonants.';
    return 'Try again — speak slower and enunciate every syllable.';
  }

  @override
  Widget build(BuildContext context) {
    return _Card(children: [
      _Eyebrow('${widget.index + 1} / ${widget.total} — ${widget.ex.label}'),
      _Title(widget.ex.title),
      _Instr(widget.ex.instruction),

      // Prompt
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _card2,
          borderRadius: BorderRadius.circular(10),
          border: const Border(left: BorderSide(color: _amber, width: 3)),
        ),
        child: Text(
          widget.ex.prompt!,
          style: const TextStyle(
              fontSize: 18,
              color: _textMain,
              fontStyle: FontStyle.italic,
              height: 1.55),
        ),
      ),

      // Waveform
      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 60,
          color: _card2,
          child: AnimatedBuilder(
            animation: _waveCtrl,
            builder: (_, __) => CustomPaint(
              size: const Size(double.infinity, 60),
              painter: _WavePainter(phase: _waveCtrl.value, active: _recording),
            ),
          ),
        ),
      ),

      // Record button
      GestureDetector(
        onTap: _sttAvailable ? _toggleRecord : null,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _recording ? const Color(0xFFd04040) : _amber,
                width: 3,
              ),
            ),
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: _recording ? 22 : 28,
                height: _recording ? 22 : 28,
                decoration: BoxDecoration(
                  color: _recording ? const Color(0xFFd04040) : _amber,
                  borderRadius: BorderRadius.circular(_recording ? 4 : 14),
                ),
              ),
            ),
          ),
        ),
      ),

      Text(
        _recording
            ? 'Recording… tap to stop'
            : (_score == null ? 'Tap to record' : 'Tap to record again'),
        style: const TextStyle(color: _textDim, fontSize: 13),
        textAlign: TextAlign.center,
      ),

      // Feedback
      if (_score != null) ...[
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _scoreColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _scoreColor.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$_score%',
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: _scoreColor)),
              const SizedBox(height: 4),
              Text(_scoreMsg,
                  style: const TextStyle(fontSize: 14, color: _textMain)),
              if (_heard.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('Heard: "$_heard"',
                    style: const TextStyle(
                        fontSize: 12,
                        color: _textDim,
                        fontStyle: FontStyle.italic)),
              ],
            ],
          ),
        ),
        Row(children: [
          Expanded(
              child: _PrimaryBtn(
                  label: 'Next Exercise',
                  onPressed: () => widget.onDone(_score!))),
          const SizedBox(width: 10),
          _SecondaryBtn(
              label: 'Retry',
              onPressed: () => setState(() {
                    _score = null;
                    _heard = '';
                  })),
        ]),
      ],

      if (!_sttAvailable)
        const Text(
          'Microphone permission required — grant it in Settings.',
          style: TextStyle(color: _warn, fontSize: 13),
          textAlign: TextAlign.center,
        ),
    ]);
  }
}

// ── Wave painter ──────────────────────────────────────────────────────────────
class _WavePainter extends CustomPainter {
  const _WavePainter({required this.phase, required this.active});
  final double phase;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = active ? _amber : _border
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    const n = 28;
    final spacing = size.width / (n + 1);
    for (var i = 0; i < n; i++) {
      final x = spacing * (i + 1);
      final wave = active ? (sin(phase * 2 * pi + i * 0.6) * 0.5 + 0.5) : 0.15;
      final h = 4 + wave * (size.height * 0.7);
      final cy = size.height / 2;
      canvas.drawLine(Offset(x, cy - h / 2), Offset(x, cy + h / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.phase != phase || old.active != active;
}

// ── Complete screen ───────────────────────────────────────────────────────────
class CompleteScreen extends StatelessWidget {
  const CompleteScreen(
      {super.key, required this.scores, required this.streak});
  final List<ExScore> scores;
  final int streak;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(),
              const Text('🎙', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 16),
              const Text('Session Complete!',
                  style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w300,
                      color: _textMain)),
              const SizedBox(height: 8),
              Text(
                '$streak day streak 🔥 — your voice is building strength.',
                style: const TextStyle(
                    fontSize: 15, color: _textDim, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              Container(
                decoration: BoxDecoration(
                  color: _card,
                  border: Border.all(color: _border),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: scores.asMap().entries.map((e) {
                    final s = e.value;
                    final isLast = e.key == scores.length - 1;
                    final Widget trailing = s.pct != null
                        ? Text('${s.pct}%',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: s.pct! >= 85
                                    ? _ok
                                    : s.pct! >= 60
                                        ? _amber
                                        : _warn))
                        : Text(s.done ? 'Done ✓' : 'Skipped',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: s.done ? _ok : _textDim));
                    return Column(children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(s.label,
                                style: const TextStyle(
                                    fontSize: 14, color: _textMain)),
                            trailing,
                          ],
                        ),
                      ),
                      if (!isLast)
                        const Divider(height: 1, color: _border),
                    ]);
                  }).toList(),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _amber,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(50)),
                    elevation: 0,
                  ),
                  child: const Text('Done',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Reusable widgets ──────────────────────────────────────────────────────────
class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 11,
          letterSpacing: 1.5,
          color: _textDim,
          fontWeight: FontWeight.w500));
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 22,
          color: _textMain,
          height: 1.3,
          fontWeight: FontWeight.w300));
}

class _Instr extends StatelessWidget {
  const _Instr(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 14, color: _textDim, height: 1.65));
}

class _PrimaryBtn extends StatelessWidget {
  const _PrimaryBtn({required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _amber,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _amberDim,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          elevation: 0,
        ),
        child: Text(label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      );
}

class _SecondaryBtn extends StatelessWidget {
  const _SecondaryBtn({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: _textDim,
          side: const BorderSide(color: _border),
          padding:
              const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Text(label, style: const TextStyle(fontSize: 15)),
      );
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge({required this.streak});
  final int streak;
  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: _card,
          border: Border.all(color: _border),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔥', style: TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text('$streak day streak',
                style: const TextStyle(fontSize: 14, color: _textMain)),
          ],
        ),
      );
}

// ── Settings screen ───────────────────────────────────────────────────────────
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _urlCtrl = TextEditingController();
  final _personCtrl = TextEditingController();
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    _urlCtrl.text = p.getString('vt_script_url') ?? '';
    _personCtrl.text = p.getString('vt_person') ?? 'Felix';
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('vt_script_url', _urlCtrl.text.trim());
    await p.setString('vt_person', _personCtrl.text.trim().isEmpty ? 'Felix' : _personCtrl.text.trim());
    setState(() => _saved = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _saved = false);
    });
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _personCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Row(children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: _textDim),
                ),
                const SizedBox(width: 4),
                const Text('Settings',
                    style: TextStyle(fontSize: 20, color: _textMain, fontWeight: FontWeight.w300)),
              ]),
              const SizedBox(height: 32),
              const Text('Habits sheet sync',
                  style: TextStyle(fontSize: 11, letterSpacing: 1.5, color: _textDim, fontWeight: FontWeight.w500)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _card,
                  border: Border.all(color: _border),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Apps Script URL',
                        style: TextStyle(fontSize: 13, color: _textDim)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _urlCtrl,
                      style: const TextStyle(fontSize: 13, color: _textMain),
                      decoration: InputDecoration(
                        hintText: 'https://script.google.com/macros/s/…/exec',
                        hintStyle: TextStyle(color: _textDim.withValues(alpha: 0.5), fontSize: 12),
                        filled: true,
                        fillColor: _card2,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Your name in the sheet',
                        style: TextStyle(fontSize: 13, color: _textDim)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _personCtrl,
                      style: const TextStyle(fontSize: 13, color: _textMain),
                      decoration: InputDecoration(
                        hintText: 'Felix',
                        hintStyle: TextStyle(color: _textDim.withValues(alpha: 0.5)),
                        filled: true,
                        fillColor: _card2,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'After each session, voice_training: true and your average score are written to the habits sheet for today.',
                style: TextStyle(fontSize: 12, color: _textDim, height: 1.5),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _saved ? _ok : _amber,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: Text(_saved ? 'Saved ✓' : 'Save',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
