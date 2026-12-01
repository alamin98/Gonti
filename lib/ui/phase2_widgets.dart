import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import '../core/format.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../core/tokens.dart';
import 'motion.dart';
import 'widgets.dart';

/// DD MMM YYYY (যেমন "২৪ নভে ২০২৬")
String fmtDate(DateTime d) => '${shortDate(d)} ${digits('${d.year}')}';

/// উপরের বার: ← শিরোনাম [ডানে ঐচ্ছিক বাটন]
class ScreenBar extends StatelessWidget {
  const ScreenBar({super.key, required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(children: [
        RoundIconButton(icon: 'left', onTap: () => Navigator.maybePop(context)),
        Expanded(child: Center(child: Text(title, style: Ty.s(19, FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis))),
        trailing ?? const SizedBox(width: 40),
      ]);
}

/// গোল ছোট অ্যাকশন বাটন (বদলান / মুছুন)
class CircleAction extends StatelessWidget {
  const CircleAction({super.key, required this.icon, required this.onTap, this.bg = C.surface, this.fg = C.ink700});
  final IconData icon;
  final VoidCallback onTap;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        scale: 0.88,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle, boxShadow: bg == C.surface ? Shadows.card : null),
          child: Icon(icon, size: 20, color: fg),
        ),
      );
}

class _Dot extends StatelessWidget {
  const _Dot(this.size, this.color);
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(width: size, height: size, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

/// তথ্য দেখানোর বড় navy কার্ড (নীল রং শুধু অ্যাকশনের জন্য)
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(R.xl),
        child: Container(
          width: double.infinity,
          color: C.hero,
          child: Stack(children: [
            const Positioned(right: -50, top: -60, child: _Dot(170, C.white08)),
            const Positioned(left: -40, bottom: -55, child: _Dot(110, C.white06)),
            Padding(padding: const EdgeInsets.fromLTRB(18, 16, 18, 16), child: child),
          ]),
        ),
      );
}

class PillBadge extends StatelessWidget {
  const PillBadge({super.key, required this.label, required this.bg, required this.fg});
  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(R.sm)),
        child: Text(label, style: Ty.s(12, FontWeight.w700, color: fg)),
      );
}

/// লেবেলসহ ইনপুট ঘর (Figma: Input)
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint = '',
    this.icon,
    this.big = false,
    this.keyboardType,
    this.formatters,
    this.prefix,
    this.suffix,
    this.autofocus = false,
  });
  final String label;
  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final bool big;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;
  final String? prefix;
  final String? suffix;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final size = big ? 22.0 : 15.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: Ty.s(13, FontWeight.w500, color: C.ink600)),
      const SizedBox(height: 6),
      Container(
        height: big ? 60 : 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(R.md), border: Border.all(color: C.outline, width: 1.2)),
        child: Row(children: [
          if (icon != null) ...[Icon(icon, size: 18, color: C.ink600), const SizedBox(width: 8)],
          if (prefix != null) Text('$prefix ', style: Ty.s(size, big ? FontWeight.w700 : FontWeight.w600)),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              keyboardType: keyboardType,
              inputFormatters: formatters,
              style: Ty.s(size, big ? FontWeight.w700 : FontWeight.w600),
              decoration: InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
                hintText: hint,
                hintStyle: Ty.s(size, FontWeight.w400, color: C.ink400),
              ),
            ),
          ),
          if (suffix != null) Text(' $suffix', style: Ty.s(14, FontWeight.w600, color: C.ink600)),
        ]),
      ),
    ]);
  }
}

/// তারিখ বাছাই ঘর। optional = true হলে মুছে ফেলার ✕ থাকে।
class DateField extends StatelessWidget {
  const DateField({super.key, required this.label, required this.value, required this.onChanged, this.optional = false, this.first, this.last});
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final bool optional;
  final DateTime? first;
  final DateTime? last;

  Future<void> _pick(BuildContext context) async {
    final d = await showDatePicker(
      context: context,
      initialDate: value ?? DateTime.now(),
      firstDate: first ?? DateTime(2000),
      lastDate: last ?? DateTime(2100),
    );
    if (d != null) onChanged(d);
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: Ty.s(13, FontWeight.w500, color: C.ink600), maxLines: 1, overflow: TextOverflow.ellipsis),
      const SizedBox(height: 6),
      Pressable(
        onTap: () => _pick(context),
        scale: 0.98,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(R.md), border: Border.all(color: C.outline, width: 1.2)),
          child: Row(children: [
            const Icon(Icons.calendar_today_rounded, size: 18, color: C.ink600),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value == null ? t('pick_date') : fmtDate(value!),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Ty.s(15, value == null ? FontWeight.w400 : FontWeight.w600, color: value == null ? C.ink400 : C.text),
              ),
            ),
            if (optional && value != null)
              GestureDetector(onTap: () => onChanged(null), child: const Icon(Icons.close_rounded, size: 18, color: C.ink500)),
          ]),
        ),
      ),
    ]);
  }
}

/// দুই/তিন অপশনের সেগমেন্ট (Figma: Segmented)
class SegTabs<T> extends StatelessWidget {
  const SegTabs({super.key, required this.items, required this.value, required this.onChanged});
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: C.ink100, borderRadius: BorderRadius.circular(R.full)),
      child: Row(children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(items[i].$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: items[i].$1 == value ? C.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(R.full),
                  boxShadow: items[i].$1 == value ? Shadows.card : null,
                ),
                child: Text(items[i].$2,
                    style: Ty.s(15, items[i].$1 == value ? FontWeight.w700 : FontWeight.w500, color: items[i].$1 == value ? C.primaryStrong : C.ink600)),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

/// সুইচসহ এক লাইনের কার্ড
class SwitchCard extends StatelessWidget {
  const SwitchCard({super.key, required this.title, required this.subtitle, required this.value, required this.onChanged});
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => AppCard(
        radius: R.md,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: Ty.s(15, FontWeight.w600)),
              Text(subtitle, style: Ty.s(12, FontWeight.w400, color: C.textTertiary)),
            ]),
          ),
          Switch(value: value, onChanged: onChanged),
        ]),
      );
}

class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Text(text, textAlign: TextAlign.center, style: Ty.s(14, FontWeight.w400, color: C.textTertiary)),
      );
}

/// ছোট নিশ্চিতকরণ ডায়ালগ। হ্যাঁ হলে true।
Future<bool> confirmDialog(BuildContext context, {required String title, String? body, required String action, Color actionColor = C.expense}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.xl)),
      title: Text(title, style: Ty.s(18, FontWeight.w600)),
      content: body == null ? null : Text(body, style: Ty.s(14, FontWeight.w400, color: C.textTertiary)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'), style: Ty.s(15, FontWeight.w600, color: C.ink600))),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(action, style: Ty.s(15, FontWeight.w600, color: actionColor))),
      ],
    ),
  );
  return r == true;
}

/// টাকা + তারিখ নেওয়ার ডায়ালগ (শোধ / ফেরত / কিস্তি)। বাতিল হলে null।
Future<(int, DateTime)?> askAmountAndDate(
  BuildContext context, {
  required String title,
  required int initialPaisa,
  required String note,
  int? maxPaisa,
  String? maxError,
}) async {
  final ctrl = TextEditingController(text: initialPaisa > 0 ? _plain(initialPaisa) : '');
  var date = DateTime.now();
  String? error;
  final result = await showDialog<(int, DateTime)>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.xl)),
        title: Text(title, style: Ty.s(18, FontWeight.w600)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            LabeledField(
              label: t('amount_label'),
              controller: ctrl,
              big: true,
              prefix: '৳',
              hint: '0',
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            ),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(error!, style: Ty.s(12, FontWeight.w500, color: C.expense))),
            const SizedBox(height: 12),
            DateField(label: t('date'), value: date, onChanged: (d) => setD(() => date = d ?? date), last: DateTime.now()),
            const SizedBox(height: 12),
            Text(note, style: Ty.s(12, FontWeight.w400, color: C.textTertiary)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'), style: Ty.s(15, FontWeight.w600, color: C.ink600))),
          TextButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim());
              final paisa = v == null ? 0 : (v * 100).round();
              if (paisa <= 0) {
                setD(() => error = t('err_amount'));
                return;
              }
              if (maxPaisa != null && paisa > maxPaisa) {
                setD(() => error = maxError ?? t('pay_too_much'));
                return;
              }
              Navigator.pop(ctx, (paisa, date));
            },
            child: Text(t('save'), style: Ty.s(15, FontWeight.w600, color: C.primary)),
          ),
        ],
      ),
    ),
  );
  return result;
}

String _plain(int paisa) => paisa % 100 == 0 ? '${paisa ~/ 100}' : (paisa / 100).toStringAsFixed(2);
