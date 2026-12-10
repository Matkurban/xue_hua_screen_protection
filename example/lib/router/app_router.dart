import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';

import '../pages/monitor/monitor_page.dart';
import '../pages/protection/mask_settings_page.dart';
import '../pages/protection/protection_home_page.dart';
import '../pages/protection/scoped_vault_page.dart';
import '../pages/protection/web_settings_page.dart';
import '../pages/vault/vault_file_preview_page.dart';
import '../pages/vault/vault_files_page.dart';
import 'app_shell.dart';

AdaptiveRouter createAppRouter() {
  return AdaptiveRouter(
    initialLocation: '/protection',
    routes: <AdaptiveRouteBase>[
      AdaptiveShellRoute(
        builder: (context, shell, child) =>
            AppShell(shell: shell, child: child),
        branches: <AdaptiveBranch>[
          AdaptiveBranch(
            initialLocation: '/protection',
            routes: <AdaptiveRoute>[
              AdaptiveRoute(
                path: '/protection',
                name: 'protection',
                title: (_) => '防护控制',
                builder: (_, _) => const ProtectionHomePage(),
                routes: <AdaptiveRoute>[
                  AdaptiveRoute(
                    path: 'mask',
                    name: 'protection_mask',
                    title: (_) => '遮罩配置',
                    builder: (_, _) => const MaskSettingsPage(),
                  ),
                  AdaptiveRoute(
                    path: 'web',
                    name: 'protection_web',
                    title: (_) => 'Web 加固',
                    builder: (_, _) => const WebSettingsPage(),
                  ),
                  AdaptiveRoute(
                    path: 'scope',
                    name: 'protection_scope',
                    title: (_) => '自动防护示例',
                    builder: (_, _) => const ScopedVaultPage(),
                  ),
                ],
              ),
            ],
          ),
          AdaptiveBranch(
            initialLocation: '/vault',
            routes: <AdaptiveRoute>[
              AdaptiveRoute(
                path: '/vault',
                name: 'vault',
                title: (_) => '保密文件',
                builder: (_, _) => const VaultFilesPage(),
                routes: <AdaptiveRoute>[
                  AdaptiveRoute(
                    path: ':fileId',
                    name: 'vault_preview',
                    title: (_) => '保密预览',
                    builder: (_, state) => VaultFilePreviewPage(
                      fileId: state.pathParameters['fileId'] ?? '',
                    ),
                  ),
                ],
              ),
            ],
          ),
          AdaptiveBranch(
            initialLocation: '/monitor',
            routes: <AdaptiveRoute>[
              AdaptiveRoute(
                path: '/monitor',
                name: 'monitor',
                title: (_) => '能力与日志',
                builder: (_, _) => const MonitorPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
