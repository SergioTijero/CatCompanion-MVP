import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.navigation, super.key});
  final StatefulNavigationShell navigation;
  static const _tabs = [
    (
      label: 'Inicio',
      icon: CupertinoIcons.house,
      selected: CupertinoIcons.house_fill,
    ),
    (
      label: 'Historial',
      icon: CupertinoIcons.list_bullet,
      selected: CupertinoIcons.list_bullet,
    ),
    (
      label: 'Avisos',
      icon: CupertinoIcons.clock,
      selected: CupertinoIcons.clock_fill,
    ),
    (
      label: 'IA',
      icon: CupertinoIcons.sparkles,
      selected: CupertinoIcons.sparkles,
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: navigation,
    bottomNavigationBar: DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.selection)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(_tabs.length, (index) {
            final tab = _tabs[index];
            final selected = navigation.currentIndex == index;
            final color = selected ? AppColors.purple : AppColors.secondary;
            return Expanded(
              child: Semantics(
                selected: selected,
                button: true,
                label: tab.label,
                excludeSemantics: true,
                child: InkWell(
                  key: Key('tab-$index'),
                  onTap: () => navigation.goBranch(
                    index,
                    initialLocation: index == navigation.currentIndex,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 64,
                      minWidth: 44,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 10,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            selected ? tab.selected : tab.icon,
                            size: 24,
                            color: color,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tab.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.2,
                              color: color,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    ),
  );
}
