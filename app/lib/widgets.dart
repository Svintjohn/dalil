import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'api.dart' show HttpDalilApi;
import 'cases.dart';
import 'deadlines.dart';
import 'local_store.dart';
import 'models.dart';
import 'motion.dart';
import 'profile.dart';
import 'season.dart';
import 'sfx.dart';
import 'theme.dart';
import 'tilt.dart';

class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.child, this.padding = const EdgeInsets.all(24)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.ink.withAlpha(46), width: 1.2),
        boxShadow: [BoxShadow(color: p.ink.withAlpha(22), offset: const Offset(0, 6))],
      ),
      padding: padding,
      child: child,
    );
  }
}

/// A solid card: a thin ink border, a flat shadow, and a colour stripe on the leading edge that says how urgent or how done
/// it is. With a pointer over it, it rises a little and the border darkens. Nothing moves for people who asked for less motion.
class PremiumCard extends StatefulWidget {
  const PremiumCard({
    super.key,
    required this.child,
    this.stripe,
    this.tint,
    this.radius = 18,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.lift = true,
  });
  final Widget child;
  final Color? stripe; // the 4 pixel bar on the leading edge
  final Color? tint; // a soft wash over the whole card
  final double radius;
  final EdgeInsetsGeometry padding, margin;
  final bool lift;

  @override
  State<PremiumCard> createState() => _PremiumCardState();
}

class _PremiumCardState extends State<PremiumCard> {
  bool hover = false;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final up = hover && widget.lift && !Motion.reduced(context);
    final r = BorderRadius.circular(widget.radius);
    final stripe = widget.stripe;
    return Padding(
      padding: widget.margin,
      child: MouseRegion(
        onEnter: (_) => setState(() => hover = true),
        onExit: (_) => setState(() => hover = false),
        child: AnimatedContainer(
          duration: Motion.ms(context, 280),
          curve: Motion.smooth,
          transform: Matrix4.translationValues(0, up ? -2 : 0, 0),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: r,
            border: Border.all(color: hover ? p.ink.withAlpha(110) : p.ink.withAlpha(46), width: 1.2),
            boxShadow: [BoxShadow(color: p.ink.withAlpha(up ? 34 : 14), offset: Offset(0, up ? 8 : 4), blurRadius: up ? 14 : 0)],
          ),
          child: ClipRRect(
            borderRadius: r,
            child: Stack(children: [
              if (widget.tint != null) Positioned.fill(child: ColoredBox(color: widget.tint!)),
              Padding(padding: widget.padding, child: widget.child),
              if (stripe != null) PositionedDirectional(start: 0, top: 0, bottom: 0, width: 4, child: ColoredBox(key: const ValueKey('card-stripe'), color: stripe)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A card that rises a little when the pointer is over it.
class HoverLift extends StatefulWidget {
  const HoverLift({super.key, required this.child, this.radius = 18, this.color, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final double radius;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool hover = false;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return TiltOnHover(
      child: MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: AnimatedContainer(
        duration: Motion.ms(context, 320),
        curve: Motion.smooth,
        transform: Matrix4.translationValues(0, hover ? -3 : 0, 0),
        padding: widget.padding,
        decoration: BoxDecoration(
          color: widget.color ?? p.surface,
          borderRadius: BorderRadius.circular(widget.radius),
          border: Border.all(color: hover ? p.accent : p.line, width: hover ? 1.4 : 1),
          boxShadow: [BoxShadow(color: p.ink.withAlpha(hover ? 28 : 0), offset: const Offset(0, 6))],
        ),
        child: widget.child,
      ),
      ),
    );
  }
}

Future<T?> showSpringDialog<T>(BuildContext context, WidgetBuilder builder) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black.withAlpha(96),
    transitionDuration: Motion.ms(context, 480),
    pageBuilder: (c, a, b) => builder(c),
    transitionBuilder: (c, anim, secondary, child) {
      final v = Motion.smooth.transform(anim.value.clamp(0.0, 1.0));
      return Opacity(
        opacity: anim.value.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.94 + 0.06 * v, child: child),
      );
    },
  );
}

/// Anything that is tapped but is not a Material button. It can be reached with the Tab key, used with Enter or Space,
/// is announced as a button, and shows a clear ring while it has the keyboard focus.
class Tappable extends StatefulWidget {
  const Tappable({super.key, required this.onTap, required this.child, this.label, this.selected, this.radius = 12});
  final VoidCallback? onTap; // null: shown, but not usable
  final Widget child;
  final String? label; // what a screen reader says; the child's own text is then not read twice
  final bool? selected;
  final double radius;

  @override
  State<Tappable> createState() => _TappableState();
}

class _TappableState extends State<Tappable> {
  bool focus = false;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final on = widget.onTap != null;
    return FocusableActionDetector(
      enabled: on,
      mouseCursor: on ? SystemMouseCursors.click : MouseCursor.defer,
      onShowFocusHighlight: (v) => setState(() => focus = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          widget.onTap?.call();
          return null;
        }),
      },
      child: Semantics(
        button: true,
        enabled: on,
        selected: widget.selected,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: DecoratedBox(
            key: focus ? const ValueKey('tappable-focus') : null,
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(widget.radius), border: focus ? Border.all(color: p.ink, width: 2.2) : null),
            child: widget.label != null ? ExcludeSemantics(child: widget.child) : widget.child,
          ),
        ),
      ),
    );
  }
}

class Segmented extends StatelessWidget {
  const Segmented({super.key, required this.labels, required this.icons, required this.index, required this.onChanged});
  final List<String> labels;
  final List<IconData> icons;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final n = labels.length;
    return Container(
      height: 46,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: p.inset, borderRadius: BorderRadius.circular(13)),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: AlignmentDirectional(n == 1 ? 0 : -1 + 2 * index / (n - 1), 0),
            duration: Motion.ms(context, 560),
            curve: Motion.smooth,
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [BoxShadow(color: p.shadow, blurRadius: 6, offset: const Offset(0, 2))],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: Tappable(
                    label: labels[i],
                    selected: i == index,
                    radius: 10,
                    onTap: () => onChanged(i),
                    child: Center(
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(icons[i], size: 18, color: i == index ? p.ink : p.inkSoft),
                        const SizedBox(width: 8),
                        Flexible(child: Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: i == index ? p.ink : p.inkSoft))),
                      ]),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class Disclosure extends StatefulWidget {
  const Disclosure({super.key, required this.title, required this.child, this.icon});
  final String title;
  final Widget child;
  final IconData? icon;

  @override
  State<Disclosure> createState() => _DisclosureState();
}

class _DisclosureState extends State<Disclosure> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => open = !open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              if (widget.icon != null) ...[Icon(widget.icon, size: 18, color: p.inkSoft), const SizedBox(width: 8)],
              Expanded(child: Text(widget.title, style: TextStyle(fontWeight: FontWeight.w600, color: p.ink))),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: Motion.ms(context, 480),
                curve: Motion.smooth,
                child: Icon(Icons.expand_more, color: p.inkSoft),
              ),
            ]),
          ),
        ),
        AnimatedSize(
          duration: Motion.ms(context, 520),
          curve: Motion.smooth,
          alignment: Alignment.topCenter,
          child: open ? Padding(padding: const EdgeInsets.only(top: 4, bottom: 8), child: widget.child) : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class SettingRow extends StatelessWidget {
  const SettingRow({super.key, required this.label, required this.child, this.onTap});
  final String label;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final row = Container(
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 8, 6),
      decoration: BoxDecoration(color: p.inset, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Text(label, style: TextStyle(color: p.inkSoft)),
        const SizedBox(width: 16),
        Expanded(child: Align(alignment: AlignmentDirectional.centerEnd, child: child)),
      ]),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(borderRadius: BorderRadius.circular(14), onTap: onTap, child: row),
    );
  }
}

class LanguageDialog extends StatefulWidget {
  const LanguageDialog({super.key, required this.languages, required this.selected});
  final List<Language> languages;
  final Language selected;

  @override
  State<LanguageDialog> createState() => _LanguageDialogState();
}

class _LanguageDialogState extends State<LanguageDialog> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final q = query.trim().toLowerCase();
    final shown = widget.languages.where((l) => q.isEmpty || l.name.toLowerCase().contains(q) || l.native.toLowerCase().contains(q) || l.code.toLowerCase() == q).toList();
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 600),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Reply language', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                TextField(
                  autofocus: true,
                  decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'Search ${widget.languages.length} languages'),
                  onChanged: (v) => setState(() => query = v),
                ),
              ]),
            ),
            Expanded(
              child: shown.isEmpty
                  ? Center(child: Text('No language found.', style: TextStyle(color: p.inkSoft)))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                      itemCount: shown.length,
                      itemBuilder: (context, i) {
                        final l = shown[i];
                        final on = l.code == widget.selected.code;
                        return ListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          selected: on,
                          selectedTileColor: p.accentTint,
                          title: Text(l.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(l.tier == 'basic' ? '${l.native}  ·  less accurate' : l.native),
                          trailing: on ? Icon(Icons.check, color: p.accent) : null,
                          onTap: () => Navigator.pop(context, l),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks first, then removes everything Dalil saved on this device: cases, deadlines, sound settings and the saved page data.
Future<void> confirmClearSaved(BuildContext context, {CaseStore? cases, DeadlineStore? deadlines}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Delete all saved data?'),
      content: const Text('This removes every saved case and deadline, your name, colour and font choices, your sound and decoration settings and the saved page data from this device. It cannot be undone. Your documents were never saved.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep it')),
        TextButton(key: const ValueKey('confirm-delete'), onPressed: () => Navigator.pop(c, true), child: const Text('Delete everything')),
      ],
    ),
  );
  if (ok == true) {
    (cases ?? CaseStore.instance).clearAll();
    (deadlines ?? DeadlineStore.instance).clearAll();
    Sfx.instance.wipe();
    SeasonSettings.instance.wipe();
    Profile.instance.wipe();
    LocalStore.remove(HttpDalilApi.metaKey);
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All saved data was deleted from this device.')));
  }
}

class PrivacyDialog extends StatelessWidget {
  PrivacyDialog({super.key, required this.headline, required this.points, CaseStore? cases, DeadlineStore? deadlines})
      : cases = cases ?? CaseStore.instance,
        deadlines = deadlines ?? DeadlineStore.instance;
  final String headline;
  final List<String> points;
  final CaseStore cases;
  final DeadlineStore deadlines;

  Future<void> _confirmDelete(BuildContext context) => confirmClearSaved(context, cases: cases, deadlines: deadlines);

  Widget _saved(BuildContext context) {
    final p = Palette.of(context);
    return ValueListenableBuilder<List<CaseFile>>(
      valueListenable: cases.cases,
      builder: (context, cs, _) => ValueListenableBuilder<List<TrackedDeadline>>(
        valueListenable: deadlines.items,
        builder: (context, ds, __) {
          final empty = cs.isEmpty && ds.isEmpty;
          return Container(
            key: const ValueKey('saved-data'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: p.inset, borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                empty ? 'Nothing is saved on this device.' : 'Saved on this device: ${cs.length} case${cs.length == 1 ? '' : 's'} and ${ds.length} deadline${ds.length == 1 ? '' : 's'}. They stay in your browser only.',
                style: const TextStyle(height: 1.45),
              ),
              if (!empty)
                TextButton.icon(
                  key: const ValueKey('delete-saved'),
                  onPressed: () => _confirmDelete(context),
                  icon: Icon(Icons.delete_outline, size: 18, color: p.high),
                  label: Text('Delete all my saved data', style: TextStyle(color: p.high, fontWeight: FontWeight.w700)),
                ),
            ]),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.lock_outline, color: p.accent),
            const SizedBox(height: 12),
            Text(headline.isEmpty ? 'Your document stays yours' : headline, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            for (final l in points)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(padding: const EdgeInsets.only(top: 3), child: Icon(Icons.check, size: 18, color: p.ok)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l, style: const TextStyle(height: 1.45))),
                ]),
              ),
            const SizedBox(height: 4),
            _saved(context),
            const SizedBox(height: 8),
            Align(alignment: AlignmentDirectional.centerEnd, child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))),
          ]),
        ),
      ),
    );
  }
}

/// Shown in the result area while Dalil works: the shape of the answer, softly pulsing, with a line that says what is happening.
class PaperDemo extends StatefulWidget {
  const PaperDemo({super.key, required this.scanning});
  final bool scanning;

  @override
  State<PaperDemo> createState() => _PaperDemoState();
}

class _PaperDemoState extends State<PaperDemo> with SingleTickerProviderStateMixin {
  AnimationController? _ctl;
  final Stopwatch _clock = Stopwatch()..start();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final move = Motion.ambient && !Motion.reduced(context);
    if (move && _ctl == null) {
      _ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..addListener(_tick)
        ..repeat();
    } else if (!move && _ctl != null) {
      _ctl!.dispose();
      _ctl = null;
    }
  }

  String _shown = '';

  void _tick() {
    if (mounted && _status != _shown) setState(() {});
  }

  @override
  void dispose() {
    _ctl?.dispose();
    super.dispose();
  }

  String get _status {
    final t = _clock.elapsed.inSeconds;
    if (t < 4) return 'Reading your document';
    if (t < 10) return 'Checking official sources';
    if (t < 25) return 'Writing it in your language';
    return 'Still working. Longer documents take up to a minute.';
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = p.ink.withAlpha(dark ? 38 : 24);
    final glow = p.ink.withAlpha(dark ? 78 : 52);

    Widget bar(double h, double factor, double phase, AnimationController? c, {double radius = 6}) {
      Widget box(Color col) => FractionallySizedBox(
            widthFactor: factor,
            alignment: AlignmentDirectional.centerStart,
            child: Container(height: h, decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(radius))),
          );
      if (c == null) return box(base);
      return AnimatedBuilder(
        animation: c,
        builder: (context, _) {
          final w = (math.sin((c.value - phase) * 2 * math.pi) + 1) / 2; // a soft wave that travels down the page
          return box(Color.lerp(base, glow, w)!);
        },
      );
    }

    final c = _ctl;
    _shown = _status;
    final card = Container(
      padding: const EdgeInsets.fromLTRB(28, 26, 28, 30),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.line),
        boxShadow: [BoxShadow(color: p.shadow, blurRadius: 24, spreadRadius: -8, offset: const Offset(0, 12))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          SizedBox(width: 18, height: 18, child: c == null ? Icon(Icons.hourglass_top_rounded, size: 18, color: p.accent) : CircularProgressIndicator(strokeWidth: 2.4, color: p.accent)),
          const SizedBox(width: 12),
          Expanded(child: Text(_status, style: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 15.5))),
        ]),
        const SizedBox(height: 24),
        bar(22, 0.9, 0.0, c, radius: 8),
        const SizedBox(height: 10),
        bar(22, 0.62, 0.06, c, radius: 8),
        const SizedBox(height: 26),
        for (var i = 0; i < 3; i++) ...[
          bar(12, i == 2 ? 0.7 : 1, 0.12 + i * 0.06, c),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),
        for (var k = 0; k < 2; k++) ...[
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(color: p.inset, borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              bar(12, 0.45, 0.3 + k * 0.1, c),
              const SizedBox(height: 10),
              bar(12, 0.95, 0.36 + k * 0.1, c),
              const SizedBox(height: 8),
              bar(12, 0.8, 0.42 + k * 0.1, c),
            ]),
          ),
        ],
      ]),
    );
    return Semantics(
      liveRegion: true,
      label: '$_status. Please wait.',
      child: ExcludeSemantics(child: card),
    );
  }
}
