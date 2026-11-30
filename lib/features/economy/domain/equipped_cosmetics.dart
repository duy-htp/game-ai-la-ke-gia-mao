class EquippedCosmetics {
  const EquippedCosmetics({
    this.avatar,
    this.frame,
    this.titleVi,
    this.titleEn,
  });
  factory EquippedCosmetics.fromJson(Object? value) {
    if (value == null) return const EquippedCosmetics();
    final data = Map<String, Object?>.from(value as Map);
    String? field(String slot, String key) => data[slot] == null
        ? null
        : Map<String, Object?>.from(data[slot]! as Map)[key] as String?;
    return EquippedCosmetics(
      avatar: field('avatar', 'asset_ref'),
      frame: field('frame', 'asset_ref'),
      titleVi: field('title', 'name_vi'),
      titleEn: field('title', 'name_en'),
    );
  }
  final String? avatar, frame, titleVi, titleEn;
  String? title(String language) => language == 'vi' ? titleVi : titleEn;
  @override
  bool operator ==(Object other) =>
      other is EquippedCosmetics &&
      avatar == other.avatar &&
      frame == other.frame &&
      titleVi == other.titleVi &&
      titleEn == other.titleEn;
  @override
  int get hashCode => Object.hash(avatar, frame, titleVi, titleEn);
}
