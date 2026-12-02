import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/ilm_button.dart';
import '../../shared/widgets/jugnu.dart';

/// One-minute tour for a new teacher: four pages with Jugnu.
class TourScreen extends StatefulWidget {
  const TourScreen({super.key});

  @override
  State<TourScreen> createState() => _TourScreenState();
}

class _TourScreenState extends State<TourScreen> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final pages = [
      (JugnuPose.point, s.tour1Title, s.tour1Body),
      (JugnuPose.quiet, s.tour2Title, s.tour2Body),
      (JugnuPose.ear, s.tour3Title, s.tour3Body),
      (JugnuPose.thumbs, s.tour4Title, s.tour4Body),
    ];
    final last = _page == pages.length - 1;
    return Scaffold(
      backgroundColor: IlmColors.cream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(IlmSpace.lg),
          child: Column(
            key: const Key('tour'),
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  key: const Key('tour-skip'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(s.tourSkip),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (p) => setState(() => _page = p),
                  children: [
                    for (final (pose, title, body) in pages)
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Jugnu(pose: pose, size: 180, glow: 0.7),
                            ),
                          ),
                          const SizedBox(height: IlmSpace.lg),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium,
                          ),
                          const SizedBox(height: IlmSpace.sm),
                          Text(
                            body,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              Semantics(
                label: s.stepOf(_page + 1, pages.length),
                excludeSemantics: true,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      Container(
                        margin: const EdgeInsets.all(4),
                        width: i == _page ? 20 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _page
                              ? IlmColors.aubergine
                              : IlmColors.lavender,
                          borderRadius: BorderRadius.circular(IlmRadius.pill),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: IlmSpace.md),
              IlmButton(
                key: const Key('tour-next'),
                label: last ? s.tourDone : s.next,
                onPressed: last
                    ? () => Navigator.of(context).pop()
                    : () => _pages.nextPage(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
