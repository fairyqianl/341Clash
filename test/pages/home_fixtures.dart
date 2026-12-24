part of 'home_test.dart';

Finder _glyph(Glyph glyph) {
  final page = <Glyph, PageLabel>{
    AppGlyphs.dashboard: PageLabel.dashboard,
    AppGlyphs.tools: PageLabel.tools,
    AppGlyphs.profiles: PageLabel.profiles,
    AppGlyphs.proxies: PageLabel.proxies,
  }[glyph];
  return page == null ? find.byGlyph(glyph) : _navigationButton(page);
}

Finder _navigationButton(PageLabel page) {
  return find.byWidgetPredicate(
    (widget) =>
        widget is Semantics &&
        widget.properties.label == page.label &&
        widget.properties.selected != null,
    description: 'navigation button for $page',
  );
}

class _ThemeManagedTestApp extends StatelessWidget {
  const _ThemeManagedTestApp();

  @override
  Widget build(BuildContext context) {
    return PrismApp(
      navigatorKey: globalState.navigatorKey,
      localizationsDelegates: const [
        appLocalizationsDelegate,
        AppUiLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (_, child) => ThemeManager(child: child!),
      home: const HomePage(),
    );
  }
}

class _StatefulContent extends StatefulWidget {
  const _StatefulContent();

  @override
  State<_StatefulContent> createState() => _StatefulContentState();
}

class _StatefulContentState extends State<_StatefulContent> {
  var _count = 0;

  @override
  Widget build(BuildContext context) {
    return TestRow(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: const SizedBox(width: 80),
      title: TextButton(
        onPressed: () {
          setState(() {
            _count++;
          });
        },
        child: Text('count: $_count'),
      ),
    );
  }
}

class _NestedSearchLauncher extends StatelessWidget {
  final ValueChanged<String> onSearch;

  const _NestedSearchLauncher({required this.onSearch});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FilledButton(
        onPressed: () {
          Navigator.of(context).push(
            HostPageRoute(
              builder: (_) => Scaffold(
                title: 'Nested search',
                searchState: AppBarSearchState(onSearch: onSearch),
                body: const SizedBox(),
              ),
            ),
          );
        },
        child: const Text('Open nested search'),
      ),
    );
  }
}

final _navigationItemsProvider =
    NotifierProvider<_NavigationItems, List<NavigationItem>>(
      _NavigationItems.new,
    );

class _NavigationItems extends Notifier<List<NavigationItem>> {
  @override
  List<NavigationItem> build() => const [];

  void set(List<NavigationItem> items) => state = items;
}

class _HomeTestProfiles extends Profiles {
  final List<Profile> initial;

  _HomeTestProfiles(this.initial);

  @override
  List<Profile> build() => initial;
}

class _InitRecorder extends StatefulWidget {
  const _InitRecorder({required this.label, required this.inits});

  final PageLabel label;
  final List<PageLabel> inits;

  @override
  State<_InitRecorder> createState() => _InitRecorderState();
}

class _InitRecorderState extends State<_InitRecorder> {
  @override
  void initState() {
    super.initState();
    widget.inits.add(widget.label);
  }

  @override
  Widget build(BuildContext context) => Text('page:${widget.label.name}');
}

class _TapCounter extends StatefulWidget {
  const _TapCounter({required this.label});

  final PageLabel label;

  @override
  State<_TapCounter> createState() => _TapCounterState();
}

class _TapCounterState extends State<_TapCounter> {
  var _taps = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _taps++),
      child: Text('${widget.label.name}:$_taps'),
    );
  }
}

class _NoopSetupAction extends SetupAction {
  @override
  void autoApplyProfile() {}
}

class _ProfileValidation extends ProfilesAction {
  final attempts = <String>[];
  FutureOr<String?> Function() validate = () => null;

  @override
  Future<String?> validateConfigWithData(List<int> data) async {
    attempts.add(String.fromCharCodes(data));
    return validate();
  }
}

Future<void> _resizeFrame(
  WidgetTester tester,
  ProviderContainer container,
  double width,
) async {
  final size = Size(width, 800);
  tester.view.physicalSize = size;
  container.read(viewSizeProvider.notifier).value = size;
  await tester.pump(const Duration(milliseconds: 16));
  expect(tester.takeException(), isNull, reason: 'width: $width');
}
