import 'package:flutter/material.dart';

// Palette taken from the October 6 University Hospital logo.
const kPrimary = Color(0xFF0F5BA7); // hospital blue (buttons, links, selection)
const kNavy = Color(0xFF0B3A6B); // deep blue (titles, dark cards)
const kOrange = Color(0xFFF7941D); // logo sun orange (accent)
const kSky = Color(0xFF2AA3DF); // logo water blue (secondary accent)
const kRed = Color(0xFFC42026); // logo crescent red
const kGreen = Color(0xFF43A047);
const kBg = Color(0xFFF4F8FC);
const kGrey = Color(0xFF6B7280);
const kBorder = Color(0xFFE5E7EB);

/// Orange -> light blue header used on splash and auth screens.
const kHeaderGradient = LinearGradient(
    colors: [Color(0xFFF7941D), Color(0xFFF9B24E), Color(0xFF5BB8E8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight);
