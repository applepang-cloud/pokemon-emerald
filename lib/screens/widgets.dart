import 'package:flutter/material.dart';

class HpBar extends StatelessWidget {
  final int current, max;
  final double height;
  const HpBar({super.key, required this.current, required this.max, this.height = 8});

  @override
  Widget build(BuildContext context) {
    double ratio = max > 0 ? (current / max).clamp(0.0, 1.0) : 0;
    Color c = ratio > 0.5 ? const Color(0xFF4ade80) : ratio > 0.2 ? const Color(0xFFfbbf24) : const Color(0xFFef4444);
    return Container(
      height: height,
      decoration: BoxDecoration(color: const Color(0xFF2a2a2a), borderRadius: BorderRadius.circular(4)),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: ratio,
        child: Container(decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4))),
      ),
    );
  }
}

class ExpBar extends StatelessWidget {
  final int current, max;
  const ExpBar({super.key, required this.current, required this.max});

  @override
  Widget build(BuildContext context) {
    double ratio = max > 0 ? (current / max).clamp(0.0, 1.0) : 0;
    return Container(
      height: 4,
      decoration: BoxDecoration(color: const Color(0xFF2a2a2a), borderRadius: BorderRadius.circular(2)),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: ratio,
        child: Container(decoration: BoxDecoration(color: const Color(0xFF60a5fa), borderRadius: BorderRadius.circular(2))),
      ),
    );
  }
}

class TypeBadge extends StatelessWidget {
  final String typeName;
  const TypeBadge(this.typeName, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: _typeColor(typeName), borderRadius: BorderRadius.circular(4)),
      child: Text(typeName.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white)),
    );
  }

  static Color _typeColor(String t) {
    switch (t.toLowerCase()) {
      case 'normal': return const Color(0xFFA8A878);
      case 'fire': return const Color(0xFFF08030);
      case 'water': return const Color(0xFF6890F0);
      case 'grass': return const Color(0xFF78C850);
      case 'electric': return const Color(0xFFF8D030);
      case 'ice': return const Color(0xFF98D8D8);
      case 'fighting': return const Color(0xFFC03028);
      case 'poison': return const Color(0xFFA040A0);
      case 'ground': return const Color(0xFFE0C068);
      case 'flying': return const Color(0xFFA890F0);
      case 'psychic': return const Color(0xFFF85888);
      case 'bug': return const Color(0xFFA8B820);
      case 'rock': return const Color(0xFFB8A038);
      case 'ghost': return const Color(0xFF705898);
      case 'dragon': return const Color(0xFF7038F8);
      case 'dark': return const Color(0xFF705848);
      case 'steel': return const Color(0xFFB8B8D0);
      default: return Colors.grey;
    }
  }
}
