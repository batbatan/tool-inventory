class ImportRow {
  const ImportRow({
    required this.name,
    this.nameDe = '',
    this.typeName = '',
    this.typeNameDe = '',
    this.typeNameBg = '',
    this.typeNameEn = '',
    this.quantity = 1,
    this.nameBg = '',
    this.nameEn = '',
    this.category = 'Other',
    this.unit = 'piece',
    this.buildingName = '',
    this.buildingAddress = '',
    this.roomName = '',
    this.boxName = '',
    this.id = '',
    this.lineNumber = 0,
  });

  final String name;
  final String nameDe;
  final String typeName;
  final String typeNameDe;
  final String typeNameBg;
  final String typeNameEn;
  final int quantity;
  final String nameBg;
  final String nameEn;
  final String category;
  final String unit;
  final String buildingName;
  final String buildingAddress;
  final String roomName;
  final String boxName;
  final String id;
  final int lineNumber;
}

class ImportReport {
  const ImportReport({
    required this.createdAssets,
    required this.updatedTypes,
    required this.errors,
    this.duplicateFile = false,
  });

  final int createdAssets;
  final int updatedTypes;
  final List<String> errors;
  final bool duplicateFile;
}
