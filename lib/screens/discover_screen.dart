import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/message_model.dart';
import '../providers/chat_provider.dart';
import '../providers/discover_provider.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/error_retry_widget.dart';
import '../widgets/loading_state_widget.dart';

class DiscoverScreen extends StatefulWidget {
  final VoidCallback? onSentToChat;

  const DiscoverScreen({super.key, this.onSentToChat});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _wordCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DiscoverProvider>().loadQuotes();
      }
    });
  }

  @override
  void dispose() {
    _wordCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendToActiveChat(String text, MessageType type) async {
    final chat = context.read<ChatProvider>();
    if (chat.rooms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Create a chat room first to share this.')),
      );
      return;
    }

    String targetId = chat.selectedRoomId ?? chat.rooms.first.id;
    await chat.sendTextMessage(
      text: text,
      type: type,
      roomIdOverride: targetId,
    );
    chat.selectRoom(targetId);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Shared directly to your chat room!')),
    );
    widget.onSentToChat?.call();
  }

  @override
  Widget build(BuildContext context) {
    final discover = context.watch<DiscoverProvider>();
    final scheme = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Discover (Live API)',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.format_quote_rounded), text: 'Icebreakers'),
              Tab(icon: Icon(Icons.menu_book_rounded), text: 'Dictionary'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: DummyJSON Live Quotes API
            _buildQuotesTab(discover, scheme),
            // TAB 2: Free Dictionary Live API
            _buildDictionaryTab(discover, scheme),
          ],
        ),
      ),
    );
  }

  Widget _buildQuotesTab(DiscoverProvider discover, ColorScheme scheme) {
    switch (discover.quotesState) {
      case LoadState.idle:
      case LoadState.loading:
        return const LoadingStateWidget(
            message: 'Fetching live icebreakers...');
      case LoadState.error:
        return ErrorRetryWidget(
          message: discover.quotesError ?? 'Could not load quotes.',
          onRetry: () => discover.loadQuotes(force: true),
        );
      case LoadState.empty:
        return EmptyStateWidget(
          icon: Icons.format_quote_outlined,
          title: 'No quotes available',
          subtitle: 'The API returned an empty list.',
          actionLabel: 'Reload',
          onAction: () => discover.loadQuotes(force: true),
        );
      case LoadState.loaded:
        return RefreshIndicator(
          onRefresh: () => discover.loadQuotes(force: true),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: discover.quotes.length,
            itemBuilder: (context, index) {
              final q = discover.quotes[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '"${q.quote}"',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '— ${q.author}',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => _sendToActiveChat(
                              q.toChatText(),
                              MessageType.quote,
                            ),
                            icon: const Icon(Icons.send_rounded, size: 16),
                            label: const Text('Send to Chat'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
    }
  }

  Widget _buildDictionaryTab(DiscoverProvider discover, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _wordCtrl,
                  onSubmitted: (v) => discover.searchWord(v),
                  decoration: const InputDecoration(
                    labelText: 'Look up any English word',
                    hintText: 'e.g. flutter, algorithm, empathy',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () => discover.searchWord(_wordCtrl.text),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                ),
                child: const Text('Search'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _buildDictionaryBody(discover, scheme),
          ),
        ],
      ),
    );
  }

  Widget _buildDictionaryBody(DiscoverProvider discover, ColorScheme scheme) {
    switch (discover.dictState) {
      case LoadState.idle:
        return const EmptyStateWidget(
          icon: Icons.menu_book_outlined,
          title: 'Quick Dictionary Lookup',
          subtitle:
              'Search any word via the live Dictionary API and share its definition in chat.',
        );
      case LoadState.loading:
        return const LoadingStateWidget(
            message: 'Searching live dictionary...');
      case LoadState.error:
        return ErrorRetryWidget(
          message: discover.dictError ?? 'Search failed.',
          onRetry: () => discover.searchWord(discover.lastQuery),
        );
      case LoadState.empty:
        return EmptyStateWidget(
          icon: Icons.search_off_rounded,
          title: 'No definition found',
          subtitle:
              'We could not find "${discover.lastQuery}". Check spelling and try again.',
        );
      case LoadState.loaded:
        final entry = discover.dictEntry!;
        return ListView(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.word,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              if (entry.phonetic.isNotEmpty)
                                Text(
                                  entry.phonetic,
                                  style: TextStyle(color: scheme.primary),
                                ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => _sendToActiveChat(
                            entry.toChatText(),
                            MessageType.text,
                          ),
                          icon: const Icon(Icons.send_rounded, size: 16),
                          label: const Text('Share'),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    ...entry.meanings.take(3).map(
                          (m) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Chip(
                                  label: Text(m.partOfSpeech),
                                  visualDensity: VisualDensity.compact,
                                ),
                                const SizedBox(height: 6),
                                ...m.definitions.take(2).map(
                                      (d) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 6),
                                        child: Text('• $d'),
                                      ),
                                    ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        );
    }
  }
}
