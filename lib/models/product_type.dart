class ProductType {
  const ProductType({
    required this.code,
    required this.name,
    required this.logoAsset,
  });

  final int code;
  final String name;
  final String logoAsset;

  static const mte = ProductType(
    code: 0x00,
    name: 'LW008-MTE',
    logoAsset: 'assets/images/lw008_ic_logo.png',
  );

  static const pte = ProductType(
    code: 0x10,
    name: 'LW008-PTE',
    logoAsset: 'assets/images/lw008_ic_logo.png',
  );

  static const bge = ProductType(
    code: 0x20,
    name: 'LW001-BGE',
    logoAsset: 'assets/images/lw001_ic_logo.png',
  );

  static const mt = ProductType(
    code: 0x30,
    name: 'LW011-MT',
    logoAsset: 'assets/images/lw011_ic_logo.png',
  );

  static const values = [mte, pte, bge, mt];

  static ProductType fromCode(int code) {
    for (final type in values) {
      if (type.code == code) {
        return type;
      }
    }
    return mte;
  }
}
