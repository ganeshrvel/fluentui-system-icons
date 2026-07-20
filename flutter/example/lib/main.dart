import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';

import 'fluentui_sample_icon.dart';
import 'sample_icons.dart';

// ---------------------------------------------------------------------------
// Entry
// ---------------------------------------------------------------------------

void main() {
  runApp(const FluentUIIconKit());
}

class FluentUIIconKit extends StatefulWidget {
  const FluentUIIconKit({super.key});

  @override
  State<FluentUIIconKit> createState() => _FluentUIIconKitState();
}

class _FluentUIIconKitState extends State<FluentUIIconKit> {
  ThemeMode _themeMode = ThemeMode.dark;

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fluent Icons',
      themeMode: _themeMode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      home: IconBrowserPage(
        themeMode: _themeMode,
        onToggleTheme: _toggleTheme,
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.deepPurple,
        brightness: brightness,
      ),
      useMaterial3: true,
    );
  }
}

// ---------------------------------------------------------------------------
// Data model
// ---------------------------------------------------------------------------

class IconGroup {
  final String baseName;

  // variants[size][style] = icon
  final Map<int, Map<String, FluentUISampleIcon>> variants;

  const IconGroup({required this.baseName, required this.variants});

  // Best representative: prefer size 20 regular, fallback to anything
  FluentUISampleIcon get representative {
    if (variants[20]?['regular'] != null) {
      return variants[20]!['regular']!;
    }
    if (variants[24]?['regular'] != null) {
      return variants[24]!['regular']!;
    }
    final first = variants.values.first;
    return first.values.first;
  }

  List<int> get sortedSizes {
    final s = variants.keys.toList()..sort();
    return s;
  }
}

// Parse 'add_circle_20_regular' → baseName='add_circle', size=20, style='regular'
// ignore: unused_element
IconGroup? _parseIconName(String name) {
  final re = RegExp(r'^(.+?)_(\d+)_(regular|filled)$');
  final m = re.firstMatch(name);
  if (m == null) {
    return null;
  }
  return IconGroup(
    baseName: m.group(1)!,
    variants: {},
  );
}

Map<String, IconGroup> _buildGroups(List<FluentUISampleIcon> src) {
  final map = <String, IconGroup>{};
  final re = RegExp(r'^(.+?)_(\d+)_(regular|filled)$');

  for (final icon in src) {
    final m = re.firstMatch(icon.iconName);
    if (m == null) {
      continue;
    }
    final base = m.group(1)!;
    final size = int.parse(m.group(2)!);
    final style = m.group(3)!;

    map.putIfAbsent(
      base,
      () => IconGroup(baseName: base, variants: {}),
    );
    map[base]!.variants.putIfAbsent(size, () => {});
    map[base]!.variants[size]![style] = icon;
  }

  return map;
}

// ---------------------------------------------------------------------------
// Browser page
// ---------------------------------------------------------------------------

class IconBrowserPage extends StatefulWidget {
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  const IconBrowserPage({
    super.key,
    required this.themeMode,
    required this.onToggleTheme,
  });

  @override
  State<IconBrowserPage> createState() => _IconBrowserPageState();
}

class _IconBrowserPageState extends State<IconBrowserPage> {
  static const int _kColumns = 8;
  static const double _kCellHeight = 80.0;
  static const double _kSidebarWidth = 220.0;

  late final Map<String, IconGroup> _allGroups;
  late List<IconGroup> _filtered;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  String _searchTerm = '';
  bool _isGridMode = true;

  @override
  void initState() {
    super.initState();
    _allGroups = _buildGroups(icons);
    _filtered = _allGroups.values.toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String term) {
    final t = term.toLowerCase().trim();
    setState(() {
      _searchTerm = t;
      _filtered = t.isEmpty
          ? _allGroups.values.toList()
          : _allGroups.values.where((g) => g.baseName.contains(t)).toList();
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
    _searchFocusNode.requestFocus();
  }

  void _openDetail(IconGroup group) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => IconDetailPage(group: group),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          SizedBox(
            width: _kSidebarWidth,
            child: _buildSidebar(),
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildToolbar(),
                const Divider(height: 1, thickness: 1),
                Expanded(
                  child: _isGridMode ? _buildGrid() : _buildList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Text(
            'Fluent Icons',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        _buildSearchBar(),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
          child: Text(
            '${_filtered.length} of ${_allGroups.length} icons',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _clearSearch,
        },
        child: TextField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          autofocus: true,
          onChanged: _onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Search…',
            isDense: true,
            prefixIcon: const Icon(FluentIcons.search_24_regular, size: 16),
            suffixIcon: _searchTerm.isNotEmpty
                ? IconButton(
                    icon: const Icon(FluentIcons.dismiss_24_filled, size: 14),
                    onPressed: _clearSearch,
                    tooltip: 'Clear (Esc)',
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            contentPadding:
                const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          ),
        ),
      ),
    );
  }

  Widget _buildToolbar() {
    final isDark = widget.themeMode == ThemeMode.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          const Spacer(),
          IconButton(
            icon: Icon(
              isDark
                  ? FluentIcons.weather_sunny_24_regular
                  : FluentIcons.weather_moon_24_regular,
            ),
            tooltip: isDark ? 'Light mode' : 'Dark mode',
            onPressed: widget.onToggleTheme,
          ),
          const SizedBox(width: 8),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                icon: Icon(FluentIcons.grid_24_regular, size: 16),
                tooltip: 'Grid',
              ),
              ButtonSegment(
                value: false,
                icon: Icon(FluentIcons.list_24_regular, size: 16),
                tooltip: 'List',
              ),
            ],
            selected: {_isGridMode},
            onSelectionChanged: (val) =>
                setState(() => _isGridMode = val.first),
            style: const ButtonStyle(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    if (_filtered.isEmpty) {
      return _buildEmptyState();
    }
    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _kColumns,
        mainAxisExtent: _kCellHeight,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
      ),
      itemCount: _filtered.length,
      itemBuilder: (context, index) => _buildGridCell(_filtered[index]),
    );
  }

  Widget _buildGridCell(IconGroup group) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: group.baseName,
      waitDuration: const Duration(milliseconds: 500),
      child: InkWell(
        onTap: () => _openDetail(group),
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(group.representative.iconData, size: 22),
              const SizedBox(height: 4),
              Text(
                group.baseName,
                style: TextStyle(
                  fontSize: 9,
                  color: cs.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList() {
    if (_filtered.isEmpty) {
      return _buildEmptyState();
    }
    return ListView.builder(
      controller: _scrollController,
      itemCount: _filtered.length,
      itemExtent: 40,
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemBuilder: (context, index) {
        final group = _filtered[index];
        return ListTile(
          dense: true,
          leading: Icon(group.representative.iconData, size: 18),
          title: Text(
            group.baseName,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
          trailing: Text(
            '${group.variants.values.fold(0, (s, m) => s + m.length)} variants',
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          onTap: () => _openDetail(group),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            FluentIcons.search_24_regular,
            size: 40,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 10),
          Text(
            'No results for "$_searchTerm"',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Detail page
// ---------------------------------------------------------------------------

class IconDetailPage extends StatelessWidget {
  final IconGroup group;

  const IconDetailPage({super.key, required this.group});

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: 'FluentIcons.$text'));
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Copied: $text'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            width: 360,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sizes = group.sortedSizes;

    return Scaffold(
      appBar: AppBar(
        title: Text(group.baseName),
        leading: const BackButton(),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // One section per size
          for (final size in sizes) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8, top: 16),
              child: Text(
                '$size px',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
              ),
            ),
            Row(
              children: [
                for (final style in ['regular', 'filled']) ...[
                  if (group.variants[size]?[style] != null)
                    _VariantCard(
                      icon: group.variants[size]![style]!,
                      onCopy: (text) => _copy(context, text),
                    ),
                  const SizedBox(width: 12),
                ],
              ],
            ),
            const Divider(height: 32),
          ],
        ],
      ),
    );
  }
}

class _VariantCard extends StatelessWidget {
  final FluentUISampleIcon icon;
  final void Function(String) onCopy;

  const _VariantCard({required this.icon, required this.onCopy});

  String get _style => icon.iconName.endsWith('_filled') ? 'filled' : 'regular';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => onCopy(icon.iconName),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 120,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon.iconData, size: icon.defaultSize),
            const SizedBox(height: 10),
            Text(
              _style,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${icon.defaultSize.toInt()}px',
              style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(FluentIcons.copy_24_regular,
                    size: 12, color: cs.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  'Copy name',
                  style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
