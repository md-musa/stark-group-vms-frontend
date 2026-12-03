import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:frontend/core/router/app_router.dart';
import 'package:frontend/core/theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: FleetoraApp()));
}

class FleetoraApp extends StatefulWidget {
  final GoRouter? router;

  const FleetoraApp({super.key, this.router});

  @override
  State<FleetoraApp> createState() => _FleetoraAppState();
}

class _FleetoraAppState extends State<FleetoraApp> {
  late GoRouter _router;
  late bool _ownsRouter;

  @override
  void initState() {
    super.initState();
    _ownsRouter = widget.router == null;
    _router = widget.router ?? createAppRouter();
  }

  @override
  void didUpdateWidget(covariant FleetoraApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.router != oldWidget.router) {
      if (_ownsRouter) {
        _router.dispose();
      }
      _ownsRouter = widget.router == null;
      _router = widget.router ?? createAppRouter();
    }
  }

  @override
  void dispose() {
    if (_ownsRouter) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ShadApp.router(
      title: 'Fleetora',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      routerConfig: _router,
    );
  }
}

typedef StarkGroupVmsApp = FleetoraApp;
