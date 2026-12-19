import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../widgets/responsive_layout.dart';
import 'chat_room_screen.dart';
import 'chats_list_screen.dart';
import 'discover_screen.dart';
import 'profile_screen.dart';

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _selectedTab = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      context.read<ChatProvider>().configure(
            user: auth.currentUser,
            isDemoMode: auth.isDemoMode,
          );
    });
  }

  void _openRoomMobile(String roomId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(
          showBackButton: true,
          onOpenDiscover: () {
            Navigator.of(context).pop();
            setState(() => _selectedTab = 1);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      mobile: _buildMobileShell(),
      desktop: _buildDesktopShell(),
    );
  }

  Widget _buildMobileShell() {
    final pages = [
      ChatsListScreen(onOpenRoom: _openRoomMobile),
      DiscoverScreen(onSentToChat: () => setState(() => _selectedTab = 0)),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedTab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (idx) => setState(() => _selectedTab = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.chat_outlined),
            selectedIcon: Icon(Icons.chat_rounded),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopShell() {
    final scheme = Theme.of(context).colorScheme;
    Widget content;

    switch (_selectedTab) {
      case 0:
        content = Row(
          children: [
            SizedBox(
              width: 340,
              child: ChatsListScreen(onOpenRoom: (_) {}),
            ),
            VerticalDivider(width: 1, color: scheme.outlineVariant),
            Expanded(
              child: ChatRoomScreen(
                showBackButton: false,
                onOpenDiscover: () => setState(() => _selectedTab = 1),
              ),
            ),
          ],
        );
        break;
      case 1:
        content = DiscoverScreen(
          onSentToChat: () => setState(() => _selectedTab = 0),
        );
        break;
      default:
        content = const ProfileScreen();
    }

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _selectedTab,
            onDestinationSelected: (idx) => setState(() => _selectedTab = idx),
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                child: Icon(
                  Icons.forum_rounded,
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.chat_outlined),
                selectedIcon: Icon(Icons.chat_rounded),
                label: Text('Chats'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore_rounded),
                label: Text('Discover'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person_rounded),
                label: Text('Profile'),
              ),
            ],
          ),
          VerticalDivider(width: 1, color: scheme.outlineVariant),
          Expanded(child: content),
        ],
      ),
    );
  }
}
