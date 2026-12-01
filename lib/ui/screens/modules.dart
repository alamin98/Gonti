import 'package:flutter/material.dart';
import '../motion.dart';
import 'debt_list.dart';
import 'dps_list.dart';
import 'tools.dart';

// Phase 2 মডিউল খোলার এক জায়গা — Home ও More দুই জায়গা থেকেই এগুলো ডাকা হয়।
void openDena(BuildContext c) => Navigator.of(c).push(fadeRoute(const DebtListScreen(kind: 'dena')));
void openPawna(BuildContext c) => Navigator.of(c).push(fadeRoute(const DebtListScreen(kind: 'pawna')));
void openDps(BuildContext c) => Navigator.of(c).push(fadeRoute(const DpsListScreen()));
void openTools(BuildContext c) => Navigator.of(c).push(fadeRoute(const ToolsScreen()));
