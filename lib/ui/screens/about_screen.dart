import 'package:flutter/material.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../phase2_widgets.dart';
import '../widgets.dart';

// অ্যাপ নির্মাতার নিজের লেখা — ভাষা বদলালেও এই লেখা একই থাকে।
const _p1 = 'আমি মোঃ আল আমিন। পেশায় একজন কম্পিউটার সায়েন্স ইঞ্জিনিয়ার, প্রযুক্তি খাতে কাজ করছি ৮ বছর ধরে।';
const _p2 = 'একদিন নিজের ব্যক্তিগত হিসাব রাখার জন্য প্লে স্টোর থেকে কয়েকটা অ্যাপ নামিয়েছিলাম। আমি চেয়েছিলাম এমন একটা অ্যাপ, যা সাধারণ মানুষ সহজে ব্যবহার করতে পারবে এবং নিজের দৈনন্দিন আয়-ব্যয়ের হিসাব রাখতে পারবে। কিন্তু প্রতিটি অ্যাপই ছিল জটিল। হিসাবের নিয়ম কঠিন, নেভিগেশন গোলমেলে। এত বছর এই লাইনে কাজ করেও আমি বুঝতে অসুবিধায় পড়ছিলাম, নিজের মতো করে সাজিয়ে নিতে পারছিলাম না।';
const _p3 = 'তখনই মাথায় এল, আমার মতো মানুষেরই যদি এত কষ্ট হয়, তাহলে যাঁরা কম শিক্ষিত বা প্রযুক্তিতে অভ্যস্ত নন, তাঁরা কীভাবে এগুলো ব্যবহার করবেন?';
const _p4 = 'এই ভাবনা থেকেই Gonti-র জন্ম।';
const _p5 = 'Gonti-র ধারণা খুব সহজ:';
const _quote = 'আয় হলে জমা, খরচ হলে খরচ।';
const _p6 = 'এর বেশি কিছু বোঝার দরকার নেই। কোনো জটিল হিসাব নেই, কোনো কঠিন মেনু নেই। যে কেউ অ্যাপ খুলেই নিজের দৈনন্দিন হিসাব রাখতে পারবেন।';
const _p7 = 'Gonti তৈরি হয়েছে সবার জন্য, যাতে হিসাব রাখা হয় সহজ, আর টাকার ওপর নিজের নিয়ন্ত্রণ থাকে।';

/// সেটিংস → About App
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Widget _para(String text, {bool strong = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Text(text, style: Ty.s(strong ? 17 : 15, strong ? FontWeight.w600 : FontWeight.w400, color: strong ? C.text : C.ink700).copyWith(height: 1.65)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ScreenBar(title: t('about_app')),
            const SizedBox(height: 14),
            HeroCard(
              child: Row(children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: C.primary, borderRadius: BorderRadius.circular(R.md)),
                  child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${t('app_name')} · Gonti', style: Ty.s(22, FontWeight.w700, color: C.onHero)),
                    Text(t('about_tagline'), style: Ty.s(14, FontWeight.w500, color: C.white85)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            AppCard(
              radius: R.xl,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: SizedBox(
                width: double.infinity,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _para(_p1, strong: true),
                  _para(_p2),
                  _para(_p3),
                  _para(_p4, strong: true),
                  _para(_p5),
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: C.primary50,
                      borderRadius: BorderRadius.circular(R.md),
                      border: const Border(left: BorderSide(color: C.primary, width: 4)),
                    ),
                    child: Text(_quote, style: Ty.s(20, FontWeight.w700, color: C.primaryStrong)),
                  ),
                  _para(_p6),
                  _para(_p7),
                  const Divider(color: C.surfaceVariant, height: 24),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(children: [
                      const IconCircle(icon: Icons.person_outline_rounded, bg: C.primaryContainer, fg: C.primaryStrong, size: 40, iconSize: 20),
                      const SizedBox(width: 12),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t('about_sig').replaceFirst('— ', ''), style: Ty.s(15, FontWeight.w600)),
                        Text(t('about_role'), style: Ty.s(12, FontWeight.w400, color: C.ink600)),
                      ]),
                    ]),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
