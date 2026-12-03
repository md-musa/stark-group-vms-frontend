enum MaintenanceSortPreset {
  newestFirst('maintenanceDate', 'DESC', 'Date: Newest First'),
  oldestFirst('maintenanceDate', 'ASC', 'Date: Oldest First'),
  highestCost('cost', 'DESC', 'Cost: Highest First'),
  lowestCost('cost', 'ASC', 'Cost: Lowest First'),
  typeAsc('maintenanceType', 'ASC', 'Type: A to Z'),
  typeDesc('maintenanceType', 'DESC', 'Type: Z to A');

  final String sortBy;
  final String direction;
  final String label;

  const MaintenanceSortPreset(this.sortBy, this.direction, this.label);

  static MaintenanceSortPreset? fromSort(String sortBy, String direction) {
    final upperDir = direction.toUpperCase();
    for (final preset in values) {
      if (preset.sortBy == sortBy && preset.direction == upperDir) {
        return preset;
      }
    }
    return null;
  }
}

class MaintenanceQueryParams {
  final int page;
  final int size;
  final String sortBy;
  final String direction;

  const MaintenanceQueryParams({
    this.page = 0,
    this.size = 10,
    this.sortBy = 'maintenanceDate',
    this.direction = 'DESC',
  });

  Map<String, dynamic> toQueryParameters() {
    return {
      'page': page,
      'size': size,
      'sortBy': sortBy,
      'direction': direction,
    };
  }

  MaintenanceQueryParams copyWith({
    int? page,
    int? size,
    String? sortBy,
    String? direction,
  }) {
    return MaintenanceQueryParams(
      page: page ?? this.page,
      size: size ?? this.size,
      sortBy: sortBy ?? this.sortBy,
      direction: direction ?? this.direction,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MaintenanceQueryParams &&
        other.page == page &&
        other.size == size &&
        other.sortBy == sortBy &&
        other.direction == direction;
  }

  @override
  int get hashCode => Object.hash(page, size, sortBy, direction);
}
