import 'package:flutter/material.dart';
import '../../../../core/utils/enums/enums.dart';

class ZikrCategoryModel {
  final String title;
  final ZikrCategories category;
  final String imagePath;
  final IconData? icon;

  ZikrCategoryModel({
    required this.title,
    required this.category,
    required this.imagePath,
    this.icon,
  });
}
