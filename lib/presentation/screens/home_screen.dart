import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/notifiers/update_notifier.dart';
import '../widgets/gradient_scaffold.dart';
import '../widgets/mini_player.dart';
import '../widgets/update_dialog.dart';
import 'albums_screen.dart';
import 'favorites_screen.dart';
import 'folders_screen.dart';
import 'library_screen.dart';
import 'playlist_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 5, vsync: this);

  @override
  void initState() {
    super.initState();
    // Verifica atualização em segundo plano ao abrir o app.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final info = await ref.read(updateProvider.notifier).check();
      if (info != null && mounted) await showUpdateDialog(context);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
                  child: Row(
                    children: [
                      ShaderMask(
                        shaderCallback: AppColors.accentGradient.createShader,
                        child: const Text(
                          'Jaguar',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Text(
                        ' Music',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w300,
                          letterSpacing: -1,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Buscar',
                        icon: const Icon(Icons.search_rounded, size: 28),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SearchScreen()),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Configurações',
                        icon: const Icon(Icons.tune_rounded, size: 26),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SettingsScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
                TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.label,
                  indicator: const UnderlineTabIndicator(
                    borderSide: BorderSide(color: AppColors.primary, width: 3),
                    borderRadius: BorderRadius.all(Radius.circular(3)),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColors.textTertiary,
                  labelStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  unselectedLabelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  tabs: const [
                    Tab(text: 'Faixas'),
                    Tab(text: 'Favoritas'),
                    Tab(text: 'Pastas'),
                    Tab(text: 'Álbuns'),
                    Tab(text: 'Playlists'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: const [
                      LibraryScreen(),
                      FavoritesScreen(),
                      FoldersScreen(),
                      AlbumsScreen(),
                      PlaylistScreen(),
                    ],
                  ),
                ),
              ],
            ),
            const Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(child: MiniPlayer()),
            ),
          ],
        ),
      ),
    );
  }
}
