import 'package:frontend/features/drivers/models/driver_status.dart';

class DriverQueryParams {
  final String? search;
  final DriverStatus? status;
  final int page;
  final int size;
  final String sortBy;
  final String direction;

  const DriverQueryParams({
    this.search,
    this.status,
    this.page = 0,
    this.size = 10,
    this.sortBy = 'createdAt',
    this.direction = 'DESC',
  });

  bool get hasActiveFilters =>
      (search != null && search!.trim().isNotEmpty) || status != null;

  Map<String, dynamic> toQueryParameters() {
    final params = <String, dynamic>{
      'page': page,
      'size': size,
      'sortBy': sortBy,
      'direction': direction,
    };

    if (search != null && search!.trim().isNotEmpty) {
      params['search'] = search!.trim();
    }
    if (status != null) {
      params['status'] = status!.value;
    }

    return params;
  }

  DriverQueryParams copyWith({
    String? Function()? search,
    DriverStatus? Function()? status,
    int? page,
    int? size,
    String? sortBy,
    String? direction,
  }) {
    return DriverQueryParams(
      search: search != null ? search() : this.search,
      status: status != null ? status() : this.status,
      page: page ?? this.page,
      size: size ?? this.size,
      sortBy: sortBy ?? this.sortBy,
      direction: direction ?? this.direction,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DriverQueryParams &&
        other.search == search &&
        other.status == status &&
        other.page == page &&
        other.size == size &&
        other.sortBy == sortBy &&
        other.direction == direction;
  }

  @override
  int get hashCode =>
      Object.hash(search, status, page, size, sortBy, direction);
}
