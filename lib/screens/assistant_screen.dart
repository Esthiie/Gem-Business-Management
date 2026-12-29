import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../routes.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/photo_reader.dart';

/// AI Assistant (v3): Ask AI, Events, Trends, Captions.
///
/// The prototype shows prepared results. Step 3 connects these to the AI
/// service from the SRS (FR-AI-01 to FR-AI-04).
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

// ===================================================================
// Data used by the demo
// ===================================================================

class _Bead {
  const _Bead(this.shape, this.colour, {this.big = false, this.letter = ''});
  final String shape; // round, pearl, heart, star, flower, cube, oval, bow, butterfly, letter
  final int colour; // index into the trend palette
  final bool big;
  final String letter;
}

class _TrendIdea {
  const _TrendIdea(this.id, this.name, this.status, this.category, this.palette,
      this.beads, this.why);
  final String id;
  final String name;
  final String status;
  final String category;
  final List<Color> palette;
  final List<_Bead> beads;
  final String why;
}

const _trends = [
  _TrendIdea(
      'fruit',
      'Fruit & dessert charms',
      'Rising',
      'Phone charms',
      [Color(0xFFC0283D), Color(0xFFF2B9C6), Color(0xFFFFF1E0), Color(0xFF9DB89A), Color(0xFFE0577A)],
      [
        _Bead('round', 0), _Bead('pearl', 2), _Bead('flower', 1), _Bead('cube', 3),
        _Bead('round', 0), _Bead('pearl', 2), _Bead('heart', 4, big: true),
        _Bead('pearl', 2), _Bead('round', 0), _Bead('cube', 3), _Bead('flower', 1),
        _Bead('pearl', 2), _Bead('round', 0),
      ],
      'Cherry and strawberry charms are being shared a lot on Instagram and TikTok as Christmas gifts this month, and your Cherry charm is already your no. 1 seller.'),
  _TrendIdea(
      'names',
      'Name & initial beads',
      'Popular',
      'Bracelets',
      [Color(0xFF2F7FB5), Color(0xFFFFFFFF), Color(0xFFF2B9C6), Color(0xFF121212)],
      [
        _Bead('round', 0), _Bead('pearl', 1), _Bead('round', 2),
        _Bead('letter', 1, letter: 'Q'), _Bead('letter', 1, letter: 'U'),
        _Bead('letter', 1, letter: 'E'), _Bead('heart', 2, big: true),
        _Bead('letter', 1, letter: 'E'), _Bead('letter', 1, letter: 'N'),
        _Bead('round', 2), _Bead('pearl', 1), _Bead('round', 0),
      ],
      'Name bracelets are a favourite personal gift in December, and 4 of your custom orders this month already asked for letter beads.'),
  _TrendIdea(
      'pearl',
      'Pearl & gold mixes',
      'Rising',
      'Bracelets',
      [Color(0xFFF3EBDD), Color(0xFFE9DCC5), Color(0xFFD3A741), Color(0xFFFFFFFF)],
      [
        _Bead('pearl', 0), _Bead('oval', 2), _Bead('pearl', 3), _Bead('star', 2),
        _Bead('pearl', 0), _Bead('oval', 2), _Bead('bow', 2, big: true),
        _Bead('oval', 2), _Bead('pearl', 0), _Bead('star', 2), _Bead('pearl', 3),
        _Bead('oval', 2), _Bead('pearl', 0),
      ],
      'Soft pearl-and-gold “coquette” styles are trending for festive outfits, and they fit nicely in your RM 15 bracelet range.'),
  _TrendIdea(
      'butterfly',
      'Butterfly charms',
      'Fading',
      'Phone charms',
      [Color(0xFF9B7BC8), Color(0xFFF2B9C6), Color(0xFFEEE8F8), Color(0xFFFFFFFF)],
      [
        _Bead('round', 0), _Bead('pearl', 3), _Bead('flower', 1), _Bead('round', 2),
        _Bead('oval', 0), _Bead('pearl', 3), _Bead('butterfly', 0, big: true),
        _Bead('pearl', 3), _Bead('oval', 0), _Bead('round', 2), _Bead('flower', 1),
        _Bead('pearl', 3), _Bead('round', 0),
      ],
      'Butterfly charms still sell, but searches for them have dropped this month as bows and hearts take over.'),
];

/// Craft events found online (day = days after 1 Dec 2026).
class _FoundEvent {
  const _FoundEvent(this.id, this.name, this.when, this.day, this.where, this.note);
  final String id;
  final String name;
  final String when;
  final int day;
  final String where;
  final String note;
}

const _found = [
  _FoundEvent('xmas', 'Christmas Bazaar', '5–6 Dec 2026', 4,
      'Shopping mall atrium, Kuching', 'Vendor sign-up closes 25 Nov 2026'),
  _FoundEvent('ny', 'New Year Artisan Pop-Up', '2 Jan 2027', 32,
      'Waterfront, Kuching', 'Booth fee and slots on organiser page'),
  _FoundEvent('cny', 'Chinese New Year Craft Bazaar', '13–14 Feb 2027', 74,
      'Plaza Merdeka, Kuching', 'Vendor sign-up closes 31 Jan 2027'),
];

final _d0 = DateTime(2026, 12, 1);
DateTime _day(int n) => _d0.add(Duration(days: n));
/// Dates in Events always show the year, e.g. 2 Jan 2027.
String _fmt(int n) => '${shortDate(_day(n))} ${_day(n).year}';

// ---------- captions ----------

/// Unicode letter styles for the design name (Plain, Cursive, Bold, ...).
const _fonts = <String, List<int>?>{
  'Plain': null,
  'Cursive': [0x1D4D0, 0x1D4EA, 0],
  'Bold': [0x1D400, 0x1D41A, 0x1D7CE],
  'Typewriter': [0x1D670, 0x1D68A, 0x1D7F6],
  'Sans': [0x1D5A0, 0x1D5BA, 0x1D7E2],
};

String _fancy(String text, String style) {
  final f = _fonts[style];
  if (f == null) return text;
  final out = StringBuffer();
  for (final c in text.runes) {
    if (c >= 65 && c <= 90) {
      out.writeCharCode(f[0] + c - 65);
    } else if (c >= 97 && c <= 122) {
      out.writeCharCode(f[1] + c - 97);
    } else if (c >= 48 && c <= 57 && f[2] != 0) {
      out.writeCharCode(f[2] + c - 48);
    } else {
      out.writeCharCode(c);
    }
  }
  return out.toString();
}

const _emojis = [
  ['🍒', 'Cherries'],
  ['🎀', 'Bow'],
  ['👑', 'Crown'],
  ['🤍', 'White heart'],
  ['', 'No emoji'],
];

const _tags = [
  '#HandmadeJewelryMalaysia', '#BeadedJewelryMalaysia', '#KuchingJewelry',
  '#MalaysianJewelry', '#SupportLocalMalaysia', '#JewelryMalaysia',
  '#BeadedBraceletsMalaysia', '#CustomJewelryMalaysia', '#LocalBusinessMalaysia',
  '#JewelryInMalaysia', '#HandmadeAccessoriesMalaysia', '#BeadsMalaysia',
  '#CraftMalaysia', '#JewelryShopMalaysia', '#BeadworkMalaysia',
  '#MalaysianCrafts', '#JewelryTrendsMalaysia', '#UniqueJewelryMalaysia',
  '#AccessoriesMalaysia', '#MalaysianBusiness', '#KuchingEntrepreneur',
  '#JewelryInKuching', '#JewelryCommunityMalaysia', '#JewelryBoutiqueMalaysia',
  '#LocalJewelryMalaysia', '#BeadedDesignsMalaysia', '#KuchingLocalBusiness',
  '#CustomMadeJewelryMalaysia', '#JewelryDesignMalaysia', '#KuchingCrafts',
];

const _suggestedNames = [
  'Royal Cherry Regent',
  'Crimson Bow Blossom',
  'Cherry Pearl Princess',
];

// ---------- ask AI ----------

const _answers = [
  ['price|charge|rm',
      'Similar name bracelets from Kuching sellers on Instagram go for RM 15 to RM 25. With letter beads and a charm, RM 18 fits your other bracelets.'],
  ['low|stock|restock',
      '3 designs are running low: Coquette Bow (2 left), Violetta (2 left) and Kuromi Clips (1 left). Coquette Bow sells fastest, so start with that one.'],
  ['event|bazaar|booth|convention',
      'Christmas Bazaar (5 to 6 Dec 2026) closes vendor sign-up on 25 Nov 2026. Last year your December sales were highest on Saturday, so bring extra phone charms.'],
  ['post|instagram|facebook|caption',
      'Your Instagram posts with a hand holding the charm got twice the likes of flat photos. Post around 8 pm, when your followers are most active.'],
];

const _suggestions = [
  'Which designs are running low?',
  'How much should I charge for a name bracelet?',
  'When should I post on Instagram?',
];

// ===================================================================
// Screen
// ===================================================================

class _AssistantScreenState extends State<AssistantScreen> {
  int _tab = 0; // 0 Ask AI, 1 Events, 2 Trends, 3 Captions

  // Ask AI
  final _q = TextEditingController();
  final _chat = ScrollController();
  final List<List<String>> _msgs = [
    ['u', 'What should I make more of before Christmas Bazaar?'],
    ['a',
        'Coquette Bow Phone Charm is your top seller (31 sold) but only 2 are left. Make 8 to 10 more. Cherry charms also sell well at December events, and Pearl Heart is steady.'],
  ];

  // Events
  String _when = 'pick'; // month, next, pick
  int _from = 0;
  int? _to = 89;
  bool _pickEnd = false;
  int _calM = 0;
  bool _whenOpen = false;
  final Map<String, String> _cache = {'0:89': '9:12 am'};

  // Trends
  int _trendView = 0; // 0 For you, 1 My ideas
  String _cat = 'All';

  // Captions
  bool _photo = false;
  Uint8List? _photoBytes; // the real picture Faith picked
  PhotoReading? _reading; // colours read from the picture
  bool _reading0 = false; // reading in progress

  /// Opens the iPhone photo picker (Photo Library / Take Photo / Choose
  /// File in Safari). The AI reading of the photo is still sample text
  /// until Step 3 connects the AI service.
  Future<void> _pickPhoto() async {
    try {
      final x = await ImagePicker()
          .pickImage(source: ImageSource.gallery, maxWidth: 1200);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photo = true;
        _reading0 = true;
      });
      PhotoReading r;
      try {
        r = await PhotoReading.read(bytes);
      } catch (_) {
        r = PhotoReading(['Pink', 'Pearl']);
      }
      if (!mounted) return;
      setState(() {
        _reading = r;
        _reading0 = false;
        // New picture: new names, emojis and description from its colours.
        _product.text = r.names.first;
        _emoji = r.emojis.first;
        _reset();
      });
    } catch (_) {
      if (mounted) showToast(context, 'Could not open your photos. Try again.');
    }
  }
  final _product = TextEditingController(text: 'Cherry charm');
  final _price = TextEditingController(text: '15');
  String _nstyle = 'Cursive';
  String _emoji = '🍒';
  String _epos = 'before';
  String _len = 'Short';
  bool _verse = true;
  bool _hashtags = true;
  int _v = 0;
  bool _copied = false;
  bool _shared = false;

  @override
  void dispose() {
    _q.dispose();
    _chat.dispose();
    _product.dispose();
    _price.dispose();
    super.dispose();
  }

  // ---------------- small widgets ----------------

  Widget _chip(String label, bool on, VoidCallback onTap,
      {double fontSize = 12, bool dim = false}) {
    return Opacity(
      opacity: dim ? 0.45 : 1,
      child: Material(
        color: on ? AppColors.solid : AppColors.white,
        shape: StadiumBorder(
            side: BorderSide(color: on ? AppColors.solid : AppColors.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11),
            child: SizedBox(
              height: 30,
              child: Center(
                widthFactor: 1,
                child: Text(label,
                    style: AppText.body(fontSize,
                        color: on ? AppColors.onSolid : AppColors.ink,
                        weight: on ? FontWeight.w600 : FontWeight.w500)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chips(List<Widget> children) =>
      Wrap(spacing: 6, runSpacing: 6, children: children);

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(t,
            style: AppText.body(12,
                color: AppColors.muted, weight: FontWeight.w600)),
      );

  // ---------------- page ----------------

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    const tabs = ['Ask AI', 'Events', 'Trends', 'Captions'];
    final top = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Segmented(
        options: tabs,
        index: _tab,
        onChanged: (i) => setState(() => _tab = i),
      ),
    );
    const header = AppHeader(
        title: 'Assistant',
        subtitle: 'Ask questions, find events, spot trends, write captions');

    if (_tab == 0) {
      // Ask AI: the chat scrolls, the question box stays at the bottom.
      return Column(children: [
        header,
        top,
        Expanded(child: _askList()),
        _askFooter(),
      ]);
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        header,
        top,
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_tab == 1) ..._events(s),
              if (_tab == 2) ..._trendsTab(s),
              if (_tab == 3) ..._captions(),
            ],
          ),
        ),
      ],
    );
  }

  // =================================================================
  // Ask AI
  // =================================================================

  /// Small talk first (hi, thanks, who are you), then shop questions.
  String? _smallTalk(String q) {
    final s = context.read<AppState>();
    final name = s.nickname;
    final t = q.toLowerCase().replaceAll(RegExp(r'[^a-z\s]'), ' ').trim();
    bool has(String pattern) => RegExp(pattern).hasMatch(t);
    final hour = DateTime.now().hour;
    final part = hour < 12 ? 'morning' : (hour < 18 ? 'afternoon' : 'evening');
    if (has(r'^(hi|hello|hey|hai|helo|hii+|yo|salam|assalamualaikum)\b') ||
        has(r'^good (morning|afternoon|evening)') ||
        has(r'^(selamat) (pagi|petang|malam|tengah hari)')) {
      return 'Hi $name! 👋 Good $part. I can help with your stock, prices, booth events and Instagram posts. '
          'You have ${s.lowDesigns.length} designs running low and ${s.activeOrders.length} custom orders in progress. What would you like to know?';
    }
    if (has(r'\b(thank|thanks|thx|tq|terima kasih)\b')) {
      return 'You’re welcome, $name! 💜 Ask me anytime.';
    }
    if (has(r'how are you|how r u|apa khabar')) {
      return 'I’m doing well, thank you for asking! Ready to help Queens.Trinket shine. What do you need today?';
    }
    if (has(r'who are you|what can you do|help\b')) {
      return 'I’m your shop assistant. I read your stock, sales, orders and calendar to answer questions like '
          '“Which designs are running low?”, “What should I bring to Christmas Bazaar?” or “How much should I charge for a name bracelet?”.';
    }
    if (has(r'^(bye|goodbye|good night|see you)')) {
      return 'Bye $name! Good luck at your next booth 👑';
    }
    return null;
  }

  void _ask(String q) {
    q = q.trim();
    if (q.isEmpty) return;
    var answer = _smallTalk(q) ??
        'Here is what I found in your shop data: phone charms make up 45% of your sales, and custom orders are mostly bracelets. Ask me about stock, prices, events or posts for more detail.';
    if (_smallTalk(q) == null) {
      for (final a in _answers) {
        if (RegExp(a[0], caseSensitive: false).hasMatch(q)) {
          answer = a[1];
          break;
        }
      }
    }
    setState(() {
      _msgs.add(['u', q]);
      _msgs.add(['a', answer]);
      _q.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chat.hasClients) {
        _chat.animateTo(_chat.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Widget _askList() {
    return ListView(
      controller: _chat,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      children: [
        Text('Ask anything about your shop. Answers use your stock, sales, orders and events.',
            style: AppText.body(13, color: AppColors.muted)),
        const SizedBox(height: 12),
        for (final m in _msgs)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: m[0] == 'a'
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (m[0] == 'a') ...[
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: AppColors.lavenderTint,
                    child: Icon(Icons.auto_awesome,
                        size: 14, color: AppColors.purple),
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: m[0] == 'a' ? AppColors.white : AppColors.solid,
                      border: m[0] == 'a'
                          ? Border.all(color: AppColors.line)
                          : null,
                      borderRadius: m[0] == 'a'
                          ? const BorderRadius.only(
                              topLeft: Radius.circular(16),
                              topRight: Radius.circular(16),
                              bottomRight: Radius.circular(16),
                              bottomLeft: Radius.circular(4))
                          : const BorderRadius.only(
                              topLeft: Radius.circular(16),
                              topRight: Radius.circular(16),
                              bottomLeft: Radius.circular(16),
                              bottomRight: Radius.circular(4)),
                    ),
                    child: Text(m[1],
                        style: AppText.body(14,
                                color: m[0] == 'a'
                                    ? AppColors.ink
                                    : AppColors.onSolid)
                            .copyWith(height: 1.45)),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final q in _suggestions)
            Material(
              color: AppColors.white,
              shape: StadiumBorder(side: BorderSide(color: AppColors.lavender)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => _ask(q),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  child: Text(q,
                      style: AppText.body(12,
                          color: AppColors.purple, weight: FontWeight.w600)),
                ),
              ),
            ),
        ]),
      ],
    );
  }

  Widget _askFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
      decoration: BoxDecoration(
        color: AppColors.bg,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(
            child: TextField(
              controller: _q,
              textInputAction: TextInputAction.send,
              onSubmitted: _ask,
              decoration: InputDecoration(
                hintText: 'Ask about stock, prices, events…',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: AppColors.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: AppColors.line),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AppColors.solid,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _ask(_q.text),
              child: const SizedBox(
                width: 46,
                height: 46,
                child: Icon(Icons.arrow_upward_rounded,
                    color: AppColors.onSolid),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Text('AI answers can be wrong. Check prices and dates before you act on them.',
            textAlign: TextAlign.center,
            style: AppText.body(11, color: AppColors.muted)),
      ]),
    );
  }

  // =================================================================
  // Events
  // =================================================================

  int get _hi => _to ?? _from;
  String get _cacheKey => '$_from:$_hi';
  String? get _cachedAt => _to == null ? null : _cache[_cacheKey];

  String get _whenLabel {
    if (_to == null) return 'From ${_fmt(_from)} · pick an end date';
    final range = '${_fmt(_from)} – ${_fmt(_hi)}';
    if (_when == 'month') return 'This month · $range';
    if (_when == 'next') return 'Next month · $range';
    return range;
  }

  void _pickDay(int n) {
    setState(() {
      _when = 'pick';
      if (!_pickEnd) {
        _from = n;
        _to = null;
        _pickEnd = true;
      } else if (n < _from) {
        _from = n;
      } else {
        _to = n;
        _pickEnd = false;
      }
    });
  }

  List<Widget> _events(AppState s) {
    final cached = _cachedAt;
    final shown = cached == null
        ? <_FoundEvent>[]
        : _found.where((e) => e.day >= _from && e.day <= _hi).toList();
    return [
      Row(children: [
        Icon(Icons.place_outlined, size: 18, color: AppColors.muted),
        const SizedBox(width: 6),
        Text('Kuching', style: AppText.body(14, weight: FontWeight.w700)),
        Flexible(
          child: Text(' · searches public event pages online',
              overflow: TextOverflow.ellipsis,
              style: AppText.body(13, color: AppColors.muted)),
        ),
      ]),
      const SizedBox(height: 10),
      FieldLabel('When',
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _whenOpen = !_whenOpen),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(children: [
                Icon(Icons.calendar_month_outlined,
                    size: 18, color: AppColors.ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_whenLabel,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(14, weight: FontWeight.w600)),
                ),
                Icon(_whenOpen ? Icons.expand_less : Icons.expand_more,
                    color: AppColors.muted),
              ]),
            ),
          )),
      if (_whenOpen) ...[const SizedBox(height: 8), _calendar()],
      const SizedBox(height: 12),
      if (cached == null && _to != null)
        PrimaryButton('Find craft events',
            icon: Icons.search_rounded,
            height: 46,
            onPressed: () => setState(() {
                  _cache[_cacheKey] = 'just now';
                  _whenOpen = false;
                })),
      if (cached != null)
        CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            Icon(Icons.history_rounded, size: 18, color: AppColors.purple),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Saved today · $cached',
                        style: AppText.body(13, weight: FontWeight.w700)),
                    Text('Same search within 24 hours',
                        style: AppText.body(12, color: AppColors.muted)),
                  ]),
            ),
            TextButton(
              onPressed: () => setState(() => _cache[_cacheKey] = 'just now'),
              child: Text('Search again',
                  style: AppText.body(13,
                      color: AppColors.purple, weight: FontWeight.w700)),
            ),
          ]),
        ),
      const SizedBox(height: 12),
      if (cached != null && shown.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text('No craft events found in these dates.',
              textAlign: TextAlign.center,
              style: AppText.body(13, color: AppColors.muted)),
        ),
      for (final e in shown) ...[
        CardBox(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(e.name,
                      style: AppText.body(15, weight: FontWeight.w700))),
              Text(e.when, style: AppText.body(13, weight: FontWeight.w600)),
            ]),
            const SizedBox(height: 2),
            Text(e.where, style: AppText.body(13, color: AppColors.muted)),
            Text(e.note,
                style: AppText.body(12,
                    color: AppColors.pinkText, weight: FontWeight.w600)),
            const SizedBox(height: 10),
            Row(children: [
              if (!s.inCalendar(e.name, _day(e.day)))
                SizedBox(
                  height: 36,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.solid,
                        foregroundColor: AppColors.onSolid),
                    onPressed: () {
                      final date = _day(e.day);
                      s.addSuggestionToCalendar(EventSuggestion(
                          id: e.id,
                          name: e.name,
                          when: e.when,
                          where: e.where,
                          note: e.note,
                          date: date));
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(SnackBar(
                          content: Text(
                              '${e.name} added to Calendar · stock check on ${shortDate(date.subtract(const Duration(days: 7)))}'),
                          action: SnackBarAction(
                            label: 'View',
                            textColor: AppColors.onSolid,
                            onPressed: () => s.showInCalendar(date),
                          ),
                        ));
                    },
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Add to calendar'),
                  ),
                )
              else
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => s.showInCalendar(_day(e.day)),
                  child: Pill('✓ In your calendar · View',
                      fg: AppColors.greenText, bg: AppColors.greenSoft),
                ),
              const Spacer(),
              TextButton(
                onPressed: () => showToast(
                    context, 'Opens the organiser page in the browser'),
                child: Text('Organiser page',
                    style: AppText.body(13,
                        color: AppColors.purple, weight: FontWeight.w700)),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 10),
      ],
      Text(
          'AI suggestions. Check dates and fees on the organiser’s page. Offline: shows your last saved results.',
          style: AppText.body(11, color: AppColors.muted)),
    ];
  }

  Widget _calendar() {
    final monthStart = DateTime(2026, 12 + _calM, 1);
    final first = monthStart.difference(_d0).inDays;
    final nDays = DateTime(monthStart.year, monthStart.month + 1, 0).day;
    final lead = monthStart.weekday % 7; // Sunday first
    final hi = _hi;
    return CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
              child: _chip('This month', _when == 'month', () {
            setState(() {
              _when = 'month';
              _from = 0;
              _to = 30;
              _pickEnd = false;
              _calM = 0;
              _whenOpen = false;
            });
          }, fontSize: 13)),
          const SizedBox(width: 8),
          Expanded(
              child: _chip('Next month', _when == 'next', () {
            setState(() {
              _when = 'next';
              _from = 31;
              _to = 61;
              _pickEnd = false;
              _calM = 1;
              _whenOpen = false;
            });
          }, fontSize: 13)),
        ]),
        const SizedBox(height: 12),
        Text('OR PICK A DATE RANGE', style: AppText.label),
        const SizedBox(height: 8),
        Row(children: [
          IconButton(
            onPressed: _calM > 0 ? () => setState(() => _calM--) : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Text('${monthNames[monthStart.month - 1]} ${monthStart.year}',
                textAlign: TextAlign.center,
                style: AppText.body(14, weight: FontWeight.w700)),
          ),
          IconButton(
            onPressed: _calM < 5 ? () => setState(() => _calM++) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ]),
        Row(children: [
          for (final d in ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
            Expanded(
              child: Text(d,
                  textAlign: TextAlign.center,
                  style: AppText.body(11,
                      color: AppColors.muted, weight: FontWeight.w700)),
            ),
        ]),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.2,
          children: [
            for (var i = 0; i < lead; i++) const SizedBox(),
            for (var d = 1; d <= nDays; d++)
              Builder(builder: (_) {
                final n = first + d - 1;
                final end = n == _from || n == hi;
                final inRange = n > _from && n < hi;
                return GestureDetector(
                  onTap: () => _pickDay(n),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: end
                          ? AppColors.solid
                          : inRange
                              ? AppColors.lavenderTint
                              : null,
                      borderRadius: BorderRadius.circular(inRange ? 0 : 10),
                      border: n == 0 && !end
                          ? Border.all(color: AppColors.purple, width: 1.5)
                          : null,
                    ),
                    child: Text('$d',
                        style: AppText.body(13,
                            color: end ? AppColors.onSolid : AppColors.ink,
                            weight:
                                end ? FontWeight.w700 : FontWeight.w400)),
                  ),
                );
              }),
          ],
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: Text(
                _pickEnd
                    ? 'Now tap the end date'
                    : 'Tap a start date, then an end date',
                style: AppText.body(12, color: AppColors.muted)),
          ),
          TextButton(
            onPressed: () => setState(() => _whenOpen = false),
            child: Text('Done',
                style: AppText.body(14,
                    color: AppColors.purple, weight: FontWeight.w700)),
          ),
        ]),
      ]),
    );
  }

  // =================================================================
  // Trends
  // =================================================================

  List<Widget> _trendsTab(AppState s) {
    final forYou = _trends
        .where((t) =>
            !s.hiddenTrends.contains(t.id) &&
            (_cat == 'All' || t.category == _cat))
        .toList();
    final ideas = _trends.where((t) => s.savedTrends.contains(t.id)).toList();
    return [
      CardBox(
        color: AppColors.lavenderTint,
        borderColor: AppColors.lavenderTint,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('BASED ON YOUR SHOP', style: AppText.label)),
            Icon(Icons.autorenew_rounded, size: 14, color: AppColors.purple),
            const SizedBox(width: 4),
            Text('Updates automatically',
                style: AppText.body(12,
                    color: AppColors.purple, weight: FontWeight.w600)),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final p in [
              'Phone charms',
              'Bracelets',
              'Pastel colours',
              'Top seller: Cherry charm'
            ])
              Pill(p, fg: AppColors.ink, bg: AppColors.white),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      Segmented(
        options: ['For you', 'My ideas (${ideas.length})'],
        index: _trendView,
        onChanged: (i) => setState(() => _trendView = i),
      ),
      const SizedBox(height: 10),
      if (_trendView == 0) ...[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final c in [
              'All',
              'Phone charms',
              'Bracelets',
              'Necklaces',
              'Hair clips'
            ]) ...[
              _chip(c, _cat == c, () => setState(() => _cat = c)),
              const SizedBox(width: 6),
            ],
          ]),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Text('Updated 2 days ago',
              style: AppText.body(12, color: AppColors.muted)),
          const Spacer(),
          if (s.hiddenTrends.isNotEmpty)
            TextButton(
              onPressed: s.undoHiddenTrends,
              child: Text('${s.hiddenTrends.length} hidden · Undo',
                  style: AppText.body(12,
                      color: AppColors.purple, weight: FontWeight.w700)),
            ),
          TextButton(
            onPressed: () => showToast(context, 'Trends are up to date'),
            child: Text('Refresh',
                style: AppText.body(12,
                    color: AppColors.purple, weight: FontWeight.w700)),
          ),
        ]),
        if (forYou.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text(
                'No trends for this category yet. Tap Refresh to search again.',
                textAlign: TextAlign.center,
                style: AppText.body(13, color: AppColors.muted)),
          ),
        for (final t in forYou) ...[_trendCard(s, t, mine: false), const SizedBox(height: 10)],
        Text(
            'Suggestions from AI based on your stock, best sellers and custom orders. Check the sources before making a new design.',
            style: AppText.body(11, color: AppColors.muted)),
      ] else ...[
        if (ideas.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text('No saved ideas yet. Tap Save idea on a trend.',
                textAlign: TextAlign.center,
                style: AppText.body(13, color: AppColors.muted)),
          ),
        for (final t in ideas) ...[_trendCard(s, t, mine: true), const SizedBox(height: 10)],
        Text('Ideas you saved to make later. They stay here offline.',
            style: AppText.body(11, color: AppColors.muted)),
      ],
    ];
  }

  Widget _trendCard(AppState s, _TrendIdea t, {required bool mine}) {
    final saved = s.savedTrends.contains(t.id);
    Widget small(String label, IconData icon, VoidCallback onTap,
            {bool filled = false}) =>
        SizedBox(
          height: 34,
          child: filled
              ? FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.solid,
                      foregroundColor: AppColors.onSolid,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: AppText.body(13, weight: FontWeight.w700)),
                  onPressed: onTap,
                  icon: Icon(icon, size: 16),
                  label: Text(label),
                )
              : OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      side: BorderSide(color: AppColors.line),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: AppText.body(13, weight: FontWeight.w700)),
                  onPressed: onTap,
                  icon: Icon(icon, size: 16),
                  label: Text(label),
                ),
        );
    return CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Bead strand drawn in the trend's colours and bead shapes.
        Container(
          height: 54,
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(alignment: Alignment.center, children: [
            Positioned(
              left: 12,
              right: 12,
              child: Container(height: 1.5, color: AppColors.line),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (final b in t.beads)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: BeadShape(
                      shape: b.shape,
                      colour: t.palette[b.colour],
                      size: b.big ? 24 : (b.shape == 'oval' ? 16 : 15),
                      letter: b.letter,
                    ),
                  ),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
              child: Text(t.name,
                  style: AppText.body(15, weight: FontWeight.w700))),
          if (!mine)
            IconButton(
              tooltip: 'Not for me',
              visualDensity: VisualDensity.compact,
              onPressed: () => s.hideTrend(t.id),
              icon: Icon(Icons.close_rounded, size: 18, color: AppColors.muted),
            ),
        ]),
        Text(t.category, style: AppText.body(12, color: AppColors.muted)),
        const SizedBox(height: 6),
        Text(t.why, style: AppText.body(13).copyWith(height: 1.4)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (!mine)
            small(saved ? 'Saved' : 'Save idea',
                saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                () => s.toggleSavedTrend(t.id),
                filled: !saved),
          small('Write caption', Icons.edit_outlined, () {
            setState(() {
              _tab = 3;
              _product.text = t.name;
              _v = 0;
              _copied = false;
            });
          }),
          if (mine) ...[
            small('Add as design', Icons.add_rounded,
                () => Navigator.pushNamed(context, Routes.addDesign),
                filled: true),
            IconButton(
              tooltip: 'Remove from my ideas',
              onPressed: () => s.toggleSavedTrend(t.id),
              icon: Icon(Icons.delete_outline_rounded,
                  size: 20, color: AppColors.muted),
            ),
          ],
        ]),
      ]),
    );
  }

  // =================================================================
  // Captions
  // =================================================================

  String _caption() {
    final p = _product.text.trim().isEmpty ? 'New design' : _product.text.trim();
    final nameLine = _fancy(p, _nstyle);
    final em = _emoji;
    String head;
    if (em.isEmpty) {
      head = nameLine;
    } else {
      switch (_epos) {
        case 'after':
          head = '$nameLine $em';
          break;
        case 'both':
          head = '$em $nameLine $em';
          break;
        case 'sparkle':
          head = '˚₊‧$em $nameLine $em‧₊˚';
          break;
        default:
          head = '$em $nameLine';
      }
    }
    final priceTxt =
        'RM${_price.text.trim().isEmpty ? '0' : _price.text.trim()}';
    final priceLine =
        _fancy(priceTxt, _nstyle == 'Cursive' ? 'Sans' : _nstyle);
    final vi = _v % 2;
    final desc = [
      '$p is so named for the regal charm it carries. ${_beads()} gather together like a small crown of sweetness, fit for royalty.',
      'Presenting $p, a piece that carries the grace of a princess and the confidence of a queen. ${_beads()} come together in quiet elegance.',
    ];
    const more =
        ' Each bead is chosen and strung by hand, so no two pieces are quite the same. Wear it as a reminder that you are royalty, crowned with grace in every season.';
    const verses = [
      'Psalm 45:13 - “All glorious is the princess within her chamber; her gown is interwoven with gold.”',
      'Song of Songs 4:7 - “You are altogether beautiful, my darling; there is no flaw in you.”',
    ];
    final why = [
      'This verse speaks of the inner glory of a daughter of the King, echoing the gentle, regal beauty of $p.',
      'This verse is a reminder that true beauty is already yours, just as $p adds its quiet sparkle to your day.',
    ];
    final parts = <String>['$head\n$priceLine'];
    if (_len != 'Minimal') parts.add(desc[vi] + (_len == 'Long' ? more : ''));
    if (_len != 'Minimal' && _verse) {
      parts.add(verses[vi] + (_len == 'Long' ? '\n\n${why[vi]}' : ''));
    }
    if (_hashtags) {
      parts.add(_len == 'Minimal'
          ? '#beadedjewelry #kuchingjewelry'
          : _tags.take(_len == 'Long' ? 30 : 11).join('\n'));
    }
    return parts.join('\n\n');
  }

  /// "Cherry red and pink beads" from the photo, or the sample text.
  String _beads() =>
      _reading?.colourText ?? 'Cherry-red and blush beads around a single pearl';

  void _reset() {
    _v = 0;
    _copied = false;
    _shared = false;
  }

  List<Widget> _captions() {
    final caption = _caption();
    final pe = _emoji.isEmpty ? '✨' : _emoji;
    return [
      if (!_photo)
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _pickPhoto,
          child: Container(
            height: 120,
            decoration: BoxDecoration(
              color: AppColors.lavenderTint,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.lavender, width: 1.5),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.add_photo_alternate_outlined, size: 28),
              const SizedBox(height: 6),
              Text('Add picture',
                  style: AppText.body(14, weight: FontWeight.w700)),
              Text('AI looks at the photo and suggests a design name and caption',
                  textAlign: TextAlign.center,
                  style: AppText.body(12, color: AppColors.muted)),
            ]),
          ),
        )
      else
        CardBox(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 84,
                height: 84,
                child: _photoBytes != null
                    ? Image.memory(_photoBytes!, fit: BoxFit.cover)
                    : const ColoredBox(
                        color: Color(0xFFFCE7EF),
                        child: Center(
                          child: BeadShape(
                              shape: 'bow',
                              colour: Color(0xFFC0283D),
                              size: 34),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        _reading0
                            ? 'Reading your photo…'
                            : 'AI looked at your photo',
                        style: AppText.body(14, weight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                        _reading == null
                            ? 'Finding the bead colours…'
                            : '${_reading!.colourText}.',
                        style: AppText.body(12, color: AppColors.muted)),
                    if (_reading != null) ...[
                      const SizedBox(height: 6),
                      Row(children: [
                        for (final c in _reading!.swatches)
                          Container(
                            width: 16,
                            height: 16,
                            margin: const EdgeInsets.only(right: 5),
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: const Color(0x26121212)),
                            ),
                          ),
                      ]),
                    ],
                    TextButton(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      onPressed: _pickPhoto,
                      child: Text('Change photo',
                          style: AppText.body(13,
                              color: AppColors.purple,
                              weight: FontWeight.w700)),
                    ),
                  ]),
            ),
          ]),
        ),
      if (_photo) ...[
        _label('Suggested design names'),
        _chips([
          for (final n in (_reading?.names ?? _suggestedNames))
            _chip(n, _product.text == n, () => setState(() {
                  _product.text = n;
                  _reset();
                })),
        ]),
      ],
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          flex: 3,
          child: FieldLabel('Design name',
              child: TextField(
                  controller: _product,
                  onChanged: (_) => setState(() => _copied = false))),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: FieldLabel('Price (RM)',
              child: TextField(
                  controller: _price,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() => _copied = false))),
        ),
      ]),
      _label('Name style'),
      _chips([
        for (final k in ['Plain', 'Cursive', 'Bold', 'Typewriter'])
          _chip(_fancy(k, k), _nstyle == k, () => setState(() {
                _nstyle = k;
                _reset();
              }), fontSize: 13),
      ]),
      _label(_reading != null
          ? 'Emoji · picked from your photo’s colours'
          : 'Emoji'),
      _chips([
        for (final e in [
          for (final x in (_reading?.emojis ?? const <String>[]))
            [x, 'Emoji'],
          if (_reading == null) ..._emojis.where((e) => e[0].isNotEmpty),
          ['', 'No emoji'],
        ])
          Tooltip(
            message: e[1],
            child: _chip(e[0].isEmpty ? 'None' : e[0], _emoji == e[0],
                () => setState(() {
                      _emoji = e[0];
                      _reset();
                    }),
                fontSize: e[0].isEmpty ? 12 : 15),
          ),
      ]),
      _label('Emoji placement'),
      _chips([
        for (final p in [
          ['before', '$pe Name'],
          ['after', 'Name $pe'],
          ['both', '$pe Name $pe'],
          ['sparkle', '˚₊‧$pe Name $pe‧₊˚'],
        ])
          _chip(p[1], _epos == p[0], () => setState(() {
                _epos = p[0];
                _reset();
              }), dim: _emoji.isEmpty),
      ]),
      _label('Tone and length'),
      Row(children: [
        Pill('Royal · English', fg: AppColors.purple, bg: AppColors.purpleSoft),
        const SizedBox(width: 8),
        Expanded(
          child: _chips([
            for (final l in ['Minimal', 'Short', 'Long'])
              _chip(l, _len == l, () => setState(() {
                    _len = l;
                    _reset();
                  })),
          ]),
        ),
      ]),
      const SizedBox(height: 8),
      _chips([
        if (_len != 'Minimal')
          _chip('${_verse ? '✓' : '+'} Bible verse', _verse,
              () => setState(() {
                    _verse = !_verse;
                    _copied = false;
                  })),
        _chip('${_hashtags ? '✓' : '+'} Hashtags', _hashtags,
            () => setState(() {
                  _hashtags = !_hashtags;
                  _copied = false;
                })),
      ]),
      _label('Suggested caption'),
      CardBox(
        child: SelectableText(caption,
            style: AppText.body(14).copyWith(height: 1.45)),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: SecondaryButton(_copied ? 'Copied' : 'Copy',
              height: 46,
              icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
              onPressed: () {
            Clipboard.setData(ClipboardData(text: caption));
            setState(() => _copied = true);
          }),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SecondaryButton('Try again',
              height: 46,
              icon: Icons.refresh_rounded,
              onPressed: () => setState(() {
                    _v++;
                    _copied = false;
                  })),
        ),
      ]),
      const SizedBox(height: 10),
      PrimaryButton(
          _shared
              ? 'Caption copied · pick Instagram or Facebook'
              : 'Share to Instagram or Facebook',
          icon: Icons.ios_share_rounded,
          height: 50, onPressed: () {
        Clipboard.setData(ClipboardData(text: caption));
        setState(() {
          _shared = true;
          _copied = true;
        });
        showToast(context,
            'Caption copied. Open Instagram or Facebook and paste it.');
      }),
    ];
  }
}

// ===================================================================
// Bead shapes (Trends strand and caption photo)
// ===================================================================

class BeadShape extends StatelessWidget {
  const BeadShape(
      {super.key,
      required this.shape,
      required this.colour,
      this.size = 16,
      this.letter = ''});
  final String shape;
  final Color colour;
  final double size;
  final String letter;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _BeadPainter(shape, colour, letter)),
    );
  }
}

class _BeadPainter extends CustomPainter {
  _BeadPainter(this.shape, this.colour, this.letter);
  final String shape;
  final Color colour;
  final String letter;

  @override
  void paint(Canvas canvas, Size size) {
    // Draw on a 20 x 20 grid, scaled to the widget size.
    final k = size.width / 20;
    canvas.scale(k, k);
    final fill = Paint()..color = colour;
    final edge = Paint()
      ..color = const Color(0x33121212)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    final shine = Paint()..color = const Color(0x8CFFFFFF);

    void both(Path p) {
      canvas.drawPath(p, fill);
      canvas.drawPath(p, edge);
    }

    switch (shape) {
      case 'pearl':
        final p = Paint()
          ..shader = RadialGradient(
                  center: const Alignment(-0.3, -0.4),
                  radius: 0.8,
                  colors: [Colors.white, colour])
              .createShader(const Rect.fromLTWH(2.5, 2.5, 15, 15));
        canvas.drawCircle(const Offset(10, 10), 7.5, p);
        canvas.drawCircle(const Offset(10, 10), 7.5, edge);
        break;
      case 'heart':
        final p = Path()
          ..moveTo(10, 18)
          ..cubicTo(3, 12.5, 0.8, 8.6, 3.4, 5.2)
          ..cubicTo(5.6, 2.4, 8.7, 3.4, 10, 6)
          ..cubicTo(11.3, 3.4, 14.4, 2.4, 16.6, 5.2)
          ..cubicTo(19.2, 8.6, 17, 12.5, 10, 18)
          ..close();
        both(p);
        canvas.drawOval(
            Rect.fromCenter(center: const Offset(6.5, 7), width: 3.2, height: 2.2),
            shine);
        break;
      case 'star':
        final p = Path();
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? 8.5 : 3.8;
          final a = -math.pi / 2 + i * math.pi / 5;
          final pt = Offset(10 + r * math.cos(a), 10.5 + r * math.sin(a));
          i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
        }
        p.close();
        both(p);
        break;
      case 'flower':
        for (final o in const [
          Offset(10, 4.6),
          Offset(15.2, 8.4),
          Offset(13.2, 14.6),
          Offset(6.8, 14.6),
          Offset(4.8, 8.4),
        ]) {
          canvas.drawCircle(o, 3.6, fill);
          canvas.drawCircle(o, 3.6, edge);
        }
        canvas.drawCircle(
            const Offset(10, 10), 2.6, Paint()..color = const Color(0xFFF6D36B));
        break;
      case 'cube':
        final r = RRect.fromRectAndRadius(
            const Rect.fromLTWH(2.5, 2.5, 15, 15), const Radius.circular(3.5));
        canvas.drawRRect(r, fill);
        canvas.drawRRect(r, edge);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(5, 5, 4, 2.4), const Radius.circular(1.2)),
            shine);
        break;
      case 'oval':
        final r = Rect.fromCenter(
            center: const Offset(10, 10), width: 17, height: 10);
        canvas.drawOval(r, fill);
        canvas.drawOval(r, edge);
        canvas.drawOval(
            Rect.fromCenter(center: const Offset(7, 8.4), width: 4.8, height: 2.2),
            shine);
        break;
      case 'bow':
        final p = Path()
          ..moveTo(10, 10)
          ..lineTo(2, 4.5)
          ..lineTo(2, 15.5)
          ..close()
          ..moveTo(10, 10)
          ..lineTo(18, 4.5)
          ..lineTo(18, 15.5)
          ..close();
        both(p);
        canvas.drawCircle(const Offset(10, 10), 2.6, fill);
        canvas.drawCircle(const Offset(10, 10), 2.6, edge);
        break;
      case 'butterfly':
        for (final r in [
          Rect.fromCenter(center: const Offset(5.6, 6.6), width: 8.8, height: 9.6),
          Rect.fromCenter(center: const Offset(14.4, 6.6), width: 8.8, height: 9.6),
          Rect.fromCenter(center: const Offset(6.4, 14), width: 6.8, height: 7.2),
          Rect.fromCenter(center: const Offset(13.6, 14), width: 6.8, height: 7.2),
        ]) {
          canvas.drawOval(r, fill);
          canvas.drawOval(r, edge);
        }
        canvas.drawRRect(
            RRect.fromRectAndRadius(const Rect.fromLTWH(9.2, 4, 1.6, 13),
                const Radius.circular(0.8)),
            Paint()..color = const Color(0xFF5B4691));
        break;
      case 'letter':
        final r = RRect.fromRectAndRadius(
            const Rect.fromLTWH(2, 2, 16, 16), const Radius.circular(3));
        canvas.drawRRect(r, fill);
        canvas.drawRRect(r, edge);
        final tp = TextPainter(
          text: TextSpan(
              text: letter,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF121212))),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(10 - tp.width / 2, 10 - tp.height / 2));
        break;
      default: // round
        canvas.drawCircle(const Offset(10, 10), 8.5, fill);
        canvas.drawCircle(const Offset(10, 10), 8.5, edge);
        canvas.drawCircle(const Offset(7, 7), 2.2, shine);
    }
  }

  @override
  bool shouldRepaint(covariant _BeadPainter old) =>
      old.shape != shape || old.colour != colour || old.letter != letter;
}
