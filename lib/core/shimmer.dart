import 'package:material_ui/material_ui.dart';

import 'widgets.dart';

/// Animated shimmer wrapper that sweeps a theme-aware highlight across
/// [ShimmerBox] and [ShimmerCircle] placeholders.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? const Color(0xff1e293b) : const Color(0xffe2e8f0);
    final highlight = dark ? const Color(0xff334155) : const Color(0xfff8fafc);

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = _controller.value * 2 - 1;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(-1.0 + slide, -0.3),
            end: Alignment(1.0 + slide, 0.3),
            colors: [base, highlight, base],
            stops: const [0.15, 0.5, 0.85],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

/// Rectangular skeleton placeholder used inside [Shimmer].
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: dark ? const Color(0xff1e293b) : const Color(0xffe2e8f0),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Circular skeleton placeholder used inside [Shimmer].
class ShimmerCircle extends StatelessWidget {
  const ShimmerCircle({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) =>
      ShimmerBox(width: size, height: size, radius: size / 2);
}

/// Centered shimmer status placeholder for standalone loading panels
/// (bootstrap, session verification, and generic query fallbacks).
class StatusShimmer extends StatelessWidget {
  const StatusShimmer({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Semantics(
        liveRegion: true,
        label: title,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Shimmer(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShimmerBox(width: 42, height: 42, radius: 12),
                  SizedBox(height: 14),
                  ShimmerBox(width: 210, height: 16, radius: 6),
                  SizedBox(height: 8),
                  ShimmerBox(width: 140, height: 12, radius: 6),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Shimmer skeleton matching the [DashboardPage] layout.
class DashboardShimmer extends StatelessWidget {
  const DashboardShimmer({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: 'Loading dashboard',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResponsiveGrid(
          minWidth: 185,
          children: List.generate(
            4,
            (_) => const Panel(
              child: Shimmer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerBox(width: 110, height: 13),
                        ShimmerBox(width: 34, height: 34, radius: 10),
                      ],
                    ),
                    SizedBox(height: 14),
                    ShimmerBox(width: 88, height: 26),
                    SizedBox(height: 8),
                    ShimmerBox(width: 130, height: 11),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            const chart = Panel(
              child: Shimmer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 180, height: 16),
                    SizedBox(height: 6),
                    ShimmerBox(width: 230, height: 12),
                    SizedBox(height: 20),
                    ShimmerBox(height: 210, radius: 12),
                  ],
                ),
              ),
            );
            final users = Panel(
              child: Shimmer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ShimmerBox(width: 140, height: 16),
                    const SizedBox(height: 16),
                    for (var i = 0; i < 5; i++) ...[
                      const Row(
                        children: [
                          ShimmerCircle(size: 34),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ShimmerBox(width: 120, height: 13),
                                SizedBox(height: 6),
                                ShimmerBox(width: 160, height: 11),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (i < 4) const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
            );
            if (constraints.maxWidth < 820) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [chart, const SizedBox(height: 20), users],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(flex: 2, child: chart),
                const SizedBox(width: 20),
                Expanded(child: users),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        const TableShimmer(rows: 5, columns: 5),
      ],
    ),
  );
}

/// Shimmer skeleton matching [PortalTable] in list pages and dashboard.
class TableShimmer extends StatelessWidget {
  const TableShimmer({
    super.key,
    this.rows = 6,
    this.columns = 5,
    this.label = 'Loading records',
  });

  final int rows;
  final int columns;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: label,
    child: Panel(
      padding: const EdgeInsets.all(20),
      child: Shimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (var c = 0; c < columns; c++) ...[
                  Expanded(child: ShimmerBox(height: 12, radius: 6)),
                  if (c < columns - 1) const SizedBox(width: 16),
                ],
              ],
            ),
            const SizedBox(height: 16),
            for (var r = 0; r < rows; r++) ...[
              Row(
                children: [
                  for (var c = 0; c < columns; c++) ...[
                    Expanded(
                      child: ShimmerBox(
                        height: 14,
                        radius: 6,
                      ),
                    ),
                    if (c < columns - 1) const SizedBox(width: 16),
                  ],
                ],
              ),
              if (r < rows - 1) const SizedBox(height: 18),
            ],
            const SizedBox(height: 18),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ShimmerBox(width: 64, height: 12),
                Row(
                  children: [
                    ShimmerBox(width: 80, height: 32, radius: 10),
                    SizedBox(width: 8),
                    ShimmerBox(width: 70, height: 32, radius: 10),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Shimmer skeleton matching detail pages (User, Household, Expense).
class DetailShimmer extends StatelessWidget {
  const DetailShimmer({
    super.key,
    this.label = 'Loading details',
    this.fields = 6,
    this.showSecondaryPanel = true,
  });

  final String label;
  final int fields;
  final bool showSecondaryPanel;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: label,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Shimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 130, height: 14, radius: 6),
              SizedBox(height: 12),
              ShimmerBox(width: 240, height: 24, radius: 8),
              SizedBox(height: 8),
              ShimmerBox(width: 180, height: 12, radius: 6),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Panel(
          child: Shimmer(
            child: ResponsiveGrid(
              minWidth: 190,
              maxColumns: 3,
              children: List.generate(
                fields,
                (_) => const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 85, height: 11, radius: 5),
                    SizedBox(height: 8),
                    ShimmerBox(width: 150, height: 15, radius: 6),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (showSecondaryPanel) ...[
          const SizedBox(height: 20),
          const TableShimmer(rows: 4, columns: 4),
        ],
      ],
    ),
  );
}
