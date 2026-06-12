import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/mini_player.dart';
import 'library_screen.dart';
import 'playlist_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, // Let container background show
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2C1654), Color(0xFF0F0B1E)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.sort, color: Colors.white),
                      onPressed: () {},
                    ),
                    Row(
                      children: [
                        IconButton(icon: const Icon(Icons.auto_awesome, color: Colors.white), onPressed: () {}),
                        IconButton(icon: const Icon(Icons.search, color: Colors.white), onPressed: () {}),
                        IconButton(icon: const Icon(Icons.settings, color: Colors.white), onPressed: () {}),
                      ],
                    ),
                  ],
                ),
              ),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                indicatorColor: Colors.white,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white54,
                labelStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                unselectedLabelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.normal),
                tabAlignment: TabAlignment.start,
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(text: 'Faixas'),
                  Tab(text: 'Playlists'),
                  Tab(text: 'Pastas'),
                  Tab(text: 'Álbuns'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    const LibraryScreen(),
                    const PlaylistScreen(),
                    const Center(child: Text('Pastas em desenvolvimento', style: TextStyle(color: Colors.white))),
                    const Center(child: Text('Álbuns', style: TextStyle(color: Colors.white))),
                  ],
                ),
              ),
              const MiniPlayer(),
            ],
          ),
        ),
      ),
    );
  }
}
