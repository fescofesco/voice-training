import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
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
  const Exercise({
    required this.type,
    required this.label,
    required this.title,
    required this.instruction,
    this.duration,
    this.prompt,
  });
}

const _exercises = [
  Exercise(
    type: ExType.timer,
    label: 'Breathing',
    title: 'Diaphragm Breath',
    instruction:
        'Breathe in for 4 counts, hold for 4, out for 8. Place a hand on your belly — it should rise, not your chest.',
    duration: 60,
  ),
  Exercise(
    type: ExType.timer,
    label: 'Resonance',
    title: 'Chest Hum',
    instruction:
        'Close your lips and hum a low steady tone. Hand on sternum — feel the vibration. That buzz is your chest resonator.',
    duration: 30,
  ),
  Exercise(
    type: ExType.speak,
    label: 'Articulation',
    title: 'Tongue Twister I',
    instruction: 'Start slow — every syllable crisp. Then try faster. Clarity before speed.',
    prompt: 'Red leather yellow leather red leather yellow leather red leather yellow leather',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Articulation',
    title: 'Lip and Tip Drill',
    instruction:
        "Feel your lips and tongue tip on every consonant. Don't let sounds bleed together.",
    prompt: 'The tip of the tongue the teeth the lips the tip of the tongue the teeth the lips',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Projection',
    title: 'Fill the Room',
    instruction:
        'Imagine speaking to the far end of a large hall. Volume comes from breath, not strain.',
    prompt: 'I speak with confidence and clarity filling every corner of the room with my voice',
  ),
  Exercise(
    type: ExType.speak,
    label: 'Projection',
    title: 'Power Sentence',
    instruction: 'Land each word with equal weight. No rushing. Last word as strong as the first.',
    prompt: 'Every word I say lands with power presence and purpose',
  ),
  Exercise(
    type: ExType.timer,
    label: 'Cooldown',
    title: 'Gentle Hum',
    instruction:
        'A soft easy hum on any comfortable pitch. Loose jaw and lips. Notice vibration in your face.',
    duration: 20,
  ),
];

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
              Align(
                alignment: Alignment.centerLeft,
                child: _StreakBadge(streak: _streak),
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

  void _next(ExScore score) {
    _scores.add(score);
    if (_idx + 1 >= _exercises.length) {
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
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
          builder: (_) => CompleteScreen(scores: _scores, streak: streak)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ex = _exercises[_idx];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(current: _idx, total: _exercises.length),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: ex.type == ExType.timer
                    ? TimerCard(
                        key: ValueKey('t$_idx'),
                        ex: ex,
                        index: _idx,
                        onDone: (done) =>
                            _next(ExScore.timer(label: ex.title, done: done)))
                    : SpeakCard(
                        key: ValueKey('s$_idx'),
                        ex: ex,
                        index: _idx,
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
      {super.key, required this.ex, required this.index, required this.onDone});
  final Exercise ex;
  final int index;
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
      _Eyebrow('${widget.index + 1} / ${_exercises.length} — ${widget.ex.label}'),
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
      {super.key, required this.ex, required this.index, required this.onDone});
  final Exercise ex;
  final int index;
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
        localeId: 'en_US',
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
      _Eyebrow('${widget.index + 1} / ${_exercises.length} — ${widget.ex.label}'),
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
