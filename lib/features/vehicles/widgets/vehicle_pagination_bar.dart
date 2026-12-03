import 'package:material_ui/material_ui.dart';
import 'package:frontend/shared/widgets/app_pagination_bar.dart';

class VehiclePaginationBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final int pageSize;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onPageSizeChanged;

  const VehiclePaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.pageSize,
    required this.onPageChanged,
    required this.onPageSizeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AppPaginationBar(
      currentPage: currentPage,
      totalPages: totalPages,
      totalItems: totalItems,
      pageSize: pageSize,
      itemLabel: 'vehicles',
      onPageChanged: onPageChanged,
      onPageSizeChanged: onPageSizeChanged,
    );
  }
}
