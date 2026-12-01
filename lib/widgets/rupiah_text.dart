import 'package:flutter/material.dart';
import 'package:dompetku/core/utils/currency_utils.dart';

/// Menampilkan nominal Rupiah atau teks tersamar (`Rp •••••••`) ketika disembunyikan.
class RupiahText extends StatelessWidget {
  const RupiahText({
    super.key,
    required this.amount,
    this.isVisible = true,
    this.style,
    this.color,
    this.maxLines = 1,
  });

  final int amount;
  final bool isVisible;
  final TextStyle? style;
  final Color? color;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final text = isVisible ? amount.toRupiah() : 'Rp •••••••';
    return Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: (style ?? Theme.of(context).textTheme.bodyMedium)?.copyWith(
        color: color,
      ),
    );
  }
}
