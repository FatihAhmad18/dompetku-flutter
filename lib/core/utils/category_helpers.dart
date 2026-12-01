import 'package:flutter/material.dart';
import 'package:dompetku/data/models/category_model.dart';

/// Helper bersama untuk pengurutan prioritas kategori & pemetaan ikon Material.
class CategoryHelpers {
  CategoryHelpers._();

  static const List<String> expenseCategoryOrder = [
    'Makanan & Minuman',
    'Transportasi',
    'Bensin & BBM',
    'Listrik & Air',
    'Internet & Pulsa',
    'Kesehatan',
    'Pendidikan',
    'Hiburan & Gaya Hidup',
    'Tabungan & Investasi',
  ];

  static const List<String> defaultIncomeCategories = [
    'Gaji',
    'Bonus',
    'Investasi',
    'Penjualan',
    'Pemasukan Lainnya',
  ];

  static List<CategoryModel> sortExpenseCategories(List<CategoryModel> source) {
    final copy = List<CategoryModel>.from(source);
    copy.sort((a, b) {
      final rankA = _rank(a.name);
      final rankB = _rank(b.name);
      if (rankA != rankB) return rankA.compareTo(rankB);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return copy;
  }

  static int _rank(String name) {
    if (name.toLowerCase() == 'lainnya') return 1 << 30;
    final idx = expenseCategoryOrder
        .indexWhere((e) => e.toLowerCase() == name.toLowerCase());
    return idx >= 0 ? idx : 100;
  }

  static IconData iconForName(String name, {String? iconName}) {
    switch (iconName) {
      case 'Restaurant':
        return Icons.restaurant_rounded;
      case 'DirectionsCar':
        return Icons.directions_car_rounded;
      case 'LocalGasStation':
        return Icons.local_gas_station_rounded;
      case 'Bolt':
        return Icons.bolt_rounded;
      case 'Wifi':
        return Icons.wifi_rounded;
      case 'School':
        return Icons.school_rounded;
      case 'MedicalServices':
        return Icons.medical_services_rounded;
      case 'Movie':
        return Icons.movie_rounded;
      case 'Savings':
        return Icons.savings_rounded;
    }

    switch (name) {
      case 'Makanan & Minuman':
        return Icons.restaurant_rounded;
      case 'Transportasi':
        return Icons.directions_car_rounded;
      case 'Bensin & BBM':
        return Icons.local_gas_station_rounded;
      case 'Listrik & Air':
        return Icons.bolt_rounded;
      case 'Internet & Pulsa':
        return Icons.wifi_rounded;
      case 'Kesehatan':
        return Icons.medical_services_rounded;
      case 'Pendidikan':
        return Icons.school_rounded;
      case 'Hiburan & Gaya Hidup':
        return Icons.movie_rounded;
      case 'Tabungan & Investasi':
        return Icons.savings_rounded;
      case 'Gaji':
        return Icons.account_balance_wallet_rounded;
      case 'Bonus':
        return Icons.card_giftcard_rounded;
      case 'Investasi':
        return Icons.trending_up_rounded;
      case 'Penjualan':
        return Icons.storefront_rounded;
      case 'Lainnya':
      case 'Pemasukan Lainnya':
        return Icons.more_horiz_rounded;
      default:
        return Icons.category_rounded;
    }
  }
}
