import 'package:material_ui/material_ui.dart';

import 'country_flag.dart';
import 'details.dart';
import 'fold.dart';
import 'host_scope.dart';
import 'models.dart';
import 'options.dart';

/// Appearance and texts of the list of choices.
@immutable
class ChoiceListStyle {
  /// Creates the style.
  const ChoiceListStyle({
    required this.title,
    required this.searchHint,
    required this.noResultsText,
    required this.loadErrorText,
    required this.retryText,
    this.mode = CscPickerMode.dialog,
    this.headingStyle,
    this.itemStyle,
    this.searchBarRadius,
    this.radius,
    this.itemBuilder,
    this.flagBuilder,
    this.autofocus = true,
    this.theme,
  });

  /// Heading above the list.
  final String title;

  /// Hint in the search box.
  final String searchHint;

  /// Shown when nothing matches the search.
  final String noResultsText;

  /// Shown when the data cannot be loaded.
  final String loadErrorText;

  /// Label of the button that loads the data again.
  final String retryText;

  /// Dialog or bottom sheet.
  final CscPickerMode mode;

  /// Text style of [title].
  final TextStyle? headingStyle;

  /// Text style of the items and the search box.
  final TextStyle? itemStyle;

  /// Corner radius of the search box.
  final double? searchBarRadius;

  /// Corner radius of the dialog or sheet.
  final double? radius;

  /// Draws the items.
  final CscItemBuilder? itemBuilder;

  /// Draws the flags.
  final CscFlagBuilder? flagBuilder;

  /// Whether the search box takes the focus at once.
  final bool autofocus;

  /// Theme override.
  final ThemeData? theme;
}

/// Shows the choices that [load] returns, with the first [pinned] of them set
/// apart as favorites, and completes with the one the user picks.
Future<CscItem?> showChoiceList({
  required BuildContext context,
  required Future<List<CscItem>> Function() load,
  required ChoiceListStyle style,
  int pinned = 0,
}) {
  // Read here, because the route is not below the host's text style.
  final theme = CscHostScope.themeOf(context, style.theme);
  Widget list() => _ChoiceList(load: load, style: style, pinned: pinned);

  switch (style.mode) {
    case CscPickerMode.dialog:
      return showDialog<CscItem>(
        context: context,
        builder: (context) => CscHostScope(
          theme: theme,
          child: Dialog(
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(style.radius ?? 14),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400, maxHeight: 520),
              child: list(),
            ),
          ),
        ),
      );
    case CscPickerMode.bottomSheet:
      final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(style.radius ?? 24),
        ),
      );
      final color = theme.colorScheme.surfaceContainerLow;
      const constraints = BoxConstraints(maxWidth: 640);
      Widget sheet(BuildContext context) => CscHostScope(
        theme: theme,
        child: Padding(
          padding: EdgeInsets.only(
            top: 8,
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: FractionallySizedBox(heightFactor: 0.85, child: list()),
        ),
      );

      final navigator = Navigator.of(context);
      if (CscHostScope.hasLocalizations(navigator.context)) {
        return showModalBottomSheet<CscItem>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          clipBehavior: Clip.antiAlias,
          backgroundColor: color,
          constraints: constraints,
          shape: shape,
          builder: sheet,
        );
      }
      // The route of a modal bottom sheet needs localizations that an app on
      // package:flutter/material.dart does not have, so slide in a dialog.
      return showGeneralDialog<CscItem>(
        context: context,
        useRootNavigator: false,
        barrierDismissible: true,
        barrierLabel: MaterialLocalizations.of(
          context,
        ).modalBarrierDismissLabel,
        transitionDuration: const Duration(milliseconds: 250),
        transitionBuilder: (context, animation, _, child) => SlideTransition(
          position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
        pageBuilder: (context, _, _) => SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: constraints,
              child: Material(
                color: color,
                shape: shape,
                clipBehavior: Clip.antiAlias,
                child: sheet(context),
              ),
            ),
          ),
        ),
      );
  }
}

class _ChoiceList extends StatefulWidget {
  const _ChoiceList({
    required this.load,
    required this.style,
    required this.pinned,
  });

  final Future<List<CscItem>> Function() load;
  final ChoiceListStyle style;
  final int pinned;

  @override
  State<_ChoiceList> createState() => _ChoiceListState();
}

class _ChoiceListState extends State<_ChoiceList> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  ChoiceIndex? _index;
  List<CscItem> _results = const [];
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final items = await widget.load();
      if (!mounted) return;
      setState(() {
        _index = ChoiceIndex(items);
        _results = _index!.search(_search.text);
      });
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'csc_picker',
          context: ErrorDescription('while loading the list of choices'),
        ),
      );
      if (mounted) setState(() => _failed = true);
    }
  }

  void _onSearch(String query) {
    final index = _index;
    if (index == null) return;
    setState(() => _results = index.search(query));
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(style.searchBarRadius ?? 8);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    style.title,
                    style: style.headingStyle ?? theme.textTheme.titleMedium,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _search,
            autofocus: style.autofocus,
            autocorrect: false,
            textInputAction: TextInputAction.search,
            style: style.itemStyle,
            decoration: InputDecoration(
              isDense: true,
              hintText: style.searchHint,
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: radius),
              enabledBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            onChanged: _onSearch,
            onSubmitted: (query) {
              if (query.trim().isNotEmpty && _results.isNotEmpty) {
                Navigator.pop(context, _results.first);
              }
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(child: _buildBody(theme)),
      ],
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_failed) {
      return _Message(
        text: widget.style.loadErrorText,
        action: TextButton(
          onPressed: () {
            setState(() => _failed = false);
            _load();
          },
          child: Text(widget.style.retryText),
        ),
      );
    }
    if (_index == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_results.isEmpty) return _Message(text: widget.style.noResultsText);
    final pinned = _search.text.trim().isEmpty ? widget.pinned : 0;
    // Ripples are drawn on the nearest Material, so it must end where the list
    // does.
    return Material(
      type: MaterialType.transparency,
      clipBehavior: Clip.hardEdge,
      child: Scrollbar(
        controller: _scroll,
        child: ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.only(bottom: 8),
          itemCount: _results.length,
          itemBuilder: (context, index) {
            final tile = _buildItem(theme, _results[index]);
            if (pinned == 0 || index != pinned) return tile;
            return Column(children: [const Divider(height: 9), tile]);
          },
        ),
      ),
    );
  }

  Widget _buildItem(ThemeData theme, CscItem item) {
    void pick() => Navigator.pop(context, item);
    if (widget.style.itemBuilder case final builder?) {
      return Semantics(
        button: true,
        selected: item.isSelected,
        child: InkWell(onTap: pick, child: builder(context, item)),
      );
    }
    final subtitle = item.subtitle;
    return ListTile(
      dense: true,
      selected: item.isSelected,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: switch (item.value) {
        final CscCountryInfo country when item.flag != null => ExcludeSemantics(
          child: buildFlag(context, country, widget.style.flagBuilder, 28),
        ),
        _ => null,
      },
      title: Text(
        item.title,
        style: widget.style.itemStyle ?? const TextStyle(fontSize: 15),
      ),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: item.isSelected ? const Icon(Icons.check, size: 20) : null,
      onTap: pick,
    );
  }
}

/// The flag of [country], drawn by [builder] if there is one.
Widget buildFlag(
  BuildContext context,
  CscCountryInfo country,
  CscFlagBuilder? builder,
  double width,
) =>
    builder?.call(context, country) ??
    (CscCountryFlag.has(country.iso2)
        ? CscCountryFlag(country.iso2, width: width)
        // A country that an app added itself.
        : Text(country.flag, style: TextStyle(fontSize: width * 0.78)));

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(text, textAlign: TextAlign.center),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// Searches a list of items, ignoring case and accents.
class ChoiceIndex {
  /// Prepares [items] for searching.
  ChoiceIndex(this.items);

  /// The items, in the order they are listed without a search.
  final List<CscItem> items;

  late final List<List<String>> _names = [
    for (final item in items)
      [foldText(item.title), for (final t in item.searchTerms) foldText(t)],
  ];

  /// The items that match [query]: codes first, then names that start with
  /// it, then names with a word that does, then names that contain it.
  ///
  /// If nothing matches, an Arabic article in front of [query] is ignored.
  List<CscItem> search(String query) {
    final text = foldText(query);
    if (text.isEmpty) return items;
    final found = _find(text, query.trim().toUpperCase());
    if (found.isNotEmpty) return found;
    final bare = foldWithoutArticle(query);
    return bare == null ? found : _find(bare, null);
  }

  List<CscItem> _find(String text, String? code) {
    final ranked = List.generate(4, (_) => <CscItem>[]);
    final seen = <Object>{};
    for (var i = 0; i < items.length; i++) {
      final rank = items[i].codes.contains(code) ? 0 : _rank(_names[i], text);
      // Favorites are listed twice.
      if (rank != null && seen.add(items[i].value)) ranked[rank].add(items[i]);
    }
    return ranked.expand((group) => group).toList();
  }

  static int? _rank(List<String> names, String text) {
    int? best;
    for (final name in names) {
      final at = name.indexOf(text);
      if (at < 0) continue;
      if (at == 0) return 1;
      final rank = name.contains(' $text') ? 2 : 3;
      if (best == null || rank < best) best = rank;
    }
    return best;
  }
}
