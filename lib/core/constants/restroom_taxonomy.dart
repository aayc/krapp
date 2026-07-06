import 'package:flutter/material.dart';

/// Controlled vocabularies for restroom attributes.
///
/// Enums (rather than free-text) keep the data clean, make filtering/queries
/// possible later, and let the UI render consistent icons + labels. Values are
/// persisted to RTDB by their [name] (e.g. "cafe"), so DO NOT rename existing
/// entries without a data migration — only append new ones.

/// What kind of venue the restroom belongs to.
enum RestroomCategory {
  publicRestroom,
  restaurant,
  cafe,
  bar,
  gasStation,
  park,
  store,
  mall,
  hotel,
  transitStation,
  other;

  String get label => switch (this) {
    RestroomCategory.publicRestroom => 'Public',
    RestroomCategory.restaurant => 'Restaurant',
    RestroomCategory.cafe => 'Café',
    RestroomCategory.bar => 'Bar',
    RestroomCategory.gasStation => 'Gas station',
    RestroomCategory.park => 'Park',
    RestroomCategory.store => 'Store',
    RestroomCategory.mall => 'Mall',
    RestroomCategory.hotel => 'Hotel',
    RestroomCategory.transitStation => 'Transit',
    RestroomCategory.other => 'Other',
  };

  IconData get icon => switch (this) {
    RestroomCategory.publicRestroom => Icons.wc_rounded,
    RestroomCategory.restaurant => Icons.restaurant_rounded,
    RestroomCategory.cafe => Icons.local_cafe_rounded,
    RestroomCategory.bar => Icons.local_bar_rounded,
    RestroomCategory.gasStation => Icons.local_gas_station_rounded,
    RestroomCategory.park => Icons.park_rounded,
    RestroomCategory.store => Icons.storefront_rounded,
    RestroomCategory.mall => Icons.local_mall_rounded,
    RestroomCategory.hotel => Icons.hotel_rounded,
    RestroomCategory.transitStation => Icons.train_rounded,
    RestroomCategory.other => Icons.more_horiz_rounded,
  };

  /// Parses a stored value, defaulting to [other] for unknown/legacy strings.
  static RestroomCategory fromName(String? name) {
    return RestroomCategory.values.firstWhere(
      (c) => c.name == name,
      orElse: () => RestroomCategory.other,
    );
  }
}

/// Optional facilities available at the restroom. Rendered as toggle chips.
enum Amenity {
  toiletPaper,
  soap,
  paperTowels,
  handDryer,
  babyChanging,
  wheelchairAccessible,
  genderNeutral,
  freeToUse,
  requiresKey,
  bidet,
  menstrualProducts;

  String get label => switch (this) {
    Amenity.toiletPaper => 'Toilet paper',
    Amenity.soap => 'Soap',
    Amenity.paperTowels => 'Paper towels',
    Amenity.handDryer => 'Hand dryer',
    Amenity.babyChanging => 'Baby changing',
    Amenity.wheelchairAccessible => 'Wheelchair accessible',
    Amenity.genderNeutral => 'Gender neutral',
    Amenity.freeToUse => 'Free',
    Amenity.requiresKey => 'Key / code required',
    Amenity.bidet => 'Bidet',
    Amenity.menstrualProducts => 'Menstrual products',
  };

  IconData get icon => switch (this) {
    Amenity.toiletPaper => Icons.cleaning_services_rounded,
    Amenity.soap => Icons.soap_rounded,
    Amenity.paperTowels => Icons.dry_cleaning_rounded,
    Amenity.handDryer => Icons.air_rounded,
    Amenity.babyChanging => Icons.child_friendly_rounded,
    Amenity.wheelchairAccessible => Icons.accessible_rounded,
    Amenity.genderNeutral => Icons.wc_rounded,
    Amenity.freeToUse => Icons.money_off_rounded,
    Amenity.requiresKey => Icons.key_rounded,
    Amenity.bidet => Icons.water_drop_rounded,
    Amenity.menstrualProducts => Icons.favorite_rounded,
  };

  static Amenity? fromName(String? name) {
    for (final a in Amenity.values) {
      if (a.name == name) return a;
    }
    return null;
  }

  /// Parses a persisted set, silently dropping unknown/legacy entries.
  static Set<Amenity> setFromNames(Iterable<String> names) {
    return names.map(fromName).whereType<Amenity>().toSet();
  }
}
