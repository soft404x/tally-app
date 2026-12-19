import '../core/theme.dart';
export '../core/theme.dart';

// Use the largest unobstructed region in tabletop mode or on very narrow
// dual displays. A book-style hinge with room for two panes uses both.
Widget displayRegion(BuildContext context, Widget? child) {
  final media = MediaQuery.of(context);
  final bounds = Offset.zero & media.size;
  final regions = DisplayFeatureSubScreen.subScreensInBounds(
    bounds,
    DisplayFeatureSubScreen.avoidBounds(media),
  ).toList();
  final largest = regions.reduce(
    (a, b) => a.width * a.height >= b.width * b.height ? a : b,
  );
  final region = bookGap(media) != null ? bounds : largest;
  return Padding(
    padding: EdgeInsets.fromLTRB(
      region.left,
      region.top,
      bounds.right - region.right,
      bounds.bottom - region.bottom,
    ),
    child: MediaQuery(
      data: region == bounds
          ? media
          : media.removeDisplayFeatures(region).copyWith(size: region.size),
      child: child!,
    ),
  );
}

Rect? bookGap(MediaQueryData media) {
  final features = DisplayFeatureSubScreen.avoidBounds(media)
      .where((r) => r.height >= media.size.height);
  if (features.length != 1) return null;
  final hinge = features.single;
  if (hinge.left - media.padding.left < 340 ||
      media.size.width - hinge.right - media.padding.right < 280) {
    return null;
  }
  return hinge;
}

class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell(this.child, this.index, this.change, {super.key});
  final Widget child;
  final int index;
  final ValueChanged<int> change;
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final hinge = bookGap(media);
    final rail =
        hinge != null ||
        media.size.width >= 760 ||
        (media.size.width > media.size.height && media.size.width >= 500);
    final tabs = TabShell(index, change, vertical: rail);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xfff3d86b),
      bottomNavigationBar: rail ? null : tabs,
      body: Row(
        children: [
          SizedBox(
            width: rail ? 72 + media.padding.left : 0,
            child: rail ? tabs : null,
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeLeft: rail,
              removeBottom: !rail,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class GradientScaffold extends StatelessWidget {
  const GradientScaffold(
    this.children, {
    super.key,
    this.secondary = const [],
    this.pinnedHeader,
    this.center = false,
    this.splitWidth = 680,
  });
  final List<Widget> children, secondary;
  final Widget? pinnedHeader;
  final bool center;
  final double splitWidth;
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final hinge = bookGap(media);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: gradient),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final split =
                  hinge != null ||
                  secondary.isNotEmpty && box.maxWidth >= splitWidth;
              final width = hinge == null
                  ? box.maxWidth.clamp(0.0, split ? 1160.0 : 620.0)
                  : box.maxWidth;
              final gutter = hinge == null ? 0.0 : hinge.width;
              // The right edge is shared by the rail shell and full-screen routes.
              final right = hinge == null
                  ? width / 2
                  : media.size.width - media.padding.right - hinge.right;
              final left = split ? width - right - gutter : width;
              Widget pane(
                List<Widget> items,
                double paneWidth, {
                Widget? header,
                required bool primary,
              }) {
                final inset = paneWidth < 360 || box.maxHeight < 430
                    ? 12.0
                    : paneWidth >= 500
                    ? 28.0
                    : 20.0;
                final spacing = box.maxHeight < 620 ? 10.0 : 14.0;
                final pin =
                    header != null &&
                    box.maxHeight >= 360 &&
                    media.textScaler.scale(15) < 24;
                final content = [if (!pin && header != null) header, ...items];
                final padding = EdgeInsets.fromLTRB(
                  inset,
                  pin ? 0 : inset,
                  inset,
                  inset,
                );
                return SizedBox(
                  width: paneWidth,
                  child: Column(
                    children: [
                      if (pin)
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            inset,
                            inset,
                            inset,
                            spacing,
                          ),
                          child: header,
                        ),
                      Expanded(
                        child: ListView.separated(
                          primary: primary,
                          shrinkWrap: center,
                          padding: padding,
                          itemCount: content.length,
                          itemBuilder: (_, i) => content[i],
                          separatorBuilder: (_, i) => SizedBox(height: spacing),
                        ).centeredWhen(center),
                      ),
                    ],
                  ),
                );
              }

              return Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: width,
                  child: Row(
                    children: [
                      pane(
                        split ? children : [...children, ...secondary],
                        left,
                        header: pinnedHeader,
                        primary: true,
                      ),
                      if (split) ...[
                        SizedBox(width: gutter),
                        pane(secondary, right, primary: false),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

extension on Widget {
  Widget centeredWhen(bool enabled) => enabled ? Center(child: this) : this;
}

class CreamCard extends StatelessWidget {
  const CreamCard(
    this.child, {
    super.key,
    this.color = cream,
    this.padding = 16,
  });
  final Widget child;
  final Color color;
  final double padding;
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(23),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: EdgeInsets.all(padding), child: child),
  );
}

class ChunkyButton extends StatelessWidget {
  const ChunkyButton(
    this.label,
    this.action, {
    super.key,
    this.color = orange,
    this.icon,
  });
  final String label;
  final VoidCallback? action;
  final Color color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: action,
    icon: icon == null ? null : Icon(icon),
    label: Text(label, textAlign: TextAlign.center),
    style: FilledButton.styleFrom(
      textStyle: heading,
      foregroundColor: color == green ? Colors.white : ink,
      backgroundColor: color,
      minimumSize: const Size(48, 58),
      disabledBackgroundColor: cream.withValues(alpha: .52),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      side: const BorderSide(color: brown, width: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
  );
}

class IconCircleButton extends StatelessWidget {
  const IconCircleButton(
    this.icon,
    this.action, {
    super.key,
    this.fill = cream,
    this.tint = brown,
    this.size = 48,
    this.tip,
  });
  final IconData icon;
  final VoidCallback action;
  final Color fill, tint;
  final double size;
  final String? tip;
  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: tip,
    onPressed: action,
    style: IconButton.styleFrom(
      backgroundColor: fill,
      foregroundColor: tint,
      fixedSize: Size.square(size),
    ),
    icon: Icon(icon, size: size * .49),
  );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.label, this.color, {super.key});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      shape: const StadiumBorder(),
      color: color.withValues(alpha: .2),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      child: Text(label, style: style(12)),
    ),
  );
}

class CustomerRow extends StatelessWidget {
  const CustomerRow(
    this.name,
    this.phone,
    this.amount,
    this.status,
    this.action, {
    super.key,
  });
  final String name, phone, amount;
  final Widget status;
  final VoidCallback action;
  @override
  Widget build(BuildContext context) => Material(
    color: light,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: action,
      splashColor: pressed,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, box) {
            final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
            final compact = box.maxWidth < 276 * scale || amount.length > 20;
            final identity = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: body),
                if (phone.isNotEmpty) Text(phone, style: caption),
              ],
            );
            final balance = FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(amount, style: body, textAlign: TextAlign.end),
            );
            final avatar = CircleAvatar(
              backgroundColor: pressed,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(name.characters.first, style: heading),
              ),
            );
            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      avatar,
                      gap,
                      Expanded(child: identity),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Flexible(child: status),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: balance,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }
            return Row(
              children: [
                avatar,
                gap,
                Expanded(child: identity),
                const SizedBox(width: 6),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [balance, status],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class SegmentedToggle extends StatelessWidget {
  const SegmentedToggle(this.options, this.index, this.change, {super.key});
  final List<String> options;
  final int index;
  final ValueChanged<int> change;
  @override
  Widget build(BuildContext context) => CreamCard(
    LayoutBuilder(
      builder: (context, box) {
        final stack =
            box.maxWidth / options.length <
            MediaQuery.textScalerOf(context).scale(15) * 4.1;
        final buttons = [
          for (final (i, option) in options.indexed)
            TextButton(
              style: TextButton.styleFrom(
                backgroundColor: i == index ? orange : Colors.transparent,
                foregroundColor: ink,
                padding: const EdgeInsets.symmetric(horizontal: 3),
                minimumSize: const Size(48, 48),
              ),
              onPressed: () => change(i),
              child: Text(option, textAlign: TextAlign.center, style: body),
            ),
        ];
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: buttons,
          );
        }
        return Row(
          children: [for (final button in buttons) Expanded(child: button)],
        );
      },
    ),
    padding: 4,
  );
}

class TabShell extends StatelessWidget {
  const TabShell(this.index, this.change, {super.key, this.vertical = false});
  final bool vertical;
  final int index;
  final ValueChanged<int> change;
  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final tips = [l.home, l.customers, l.add, l.reports, l.settings];
    const icons = [
      Icons.home_rounded,
      Icons.people_alt_rounded,
      Icons.add,
      Icons.bar_chart_rounded,
      Icons.settings_rounded,
    ];
    final media = MediaQuery.of(context);
    final compact = media.size.height < 650;
    final available = media.size.width - media.padding.horizontal;
    final narrow = !vertical && available < 260;
    final buttons = [
      for (int i = 0; i < 5; i++)
        IconCircleButton(
          icons[i],
          () => change(i),
          tip: tips[i],
          size: narrow
              ? 48
              : i == 2
              ? 60
              : 50,
          fill: i == 2
              ? orange
              : i == index
              ? tan
              : Colors.transparent,
          tint: i == 2
              ? ink
              : i == index
              ? cream
              : cream.withValues(alpha: .65),
        ),
    ];
    if (vertical) {
      return ColoredBox(
        color: brown,
        child: SafeArea(
          right: false,
          child: LayoutBuilder(
            builder: (_, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final button in buttons)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: box.maxHeight < 400 ? 2 : 10,
                        ),
                        child: button,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Container(
      height: (compact ? 68.0 : 100.0).clamp(
        60 + media.padding.bottom,
        double.infinity,
      ),
      decoration: const BoxDecoration(
        color: brown,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: available < 240
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: buttons),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: buttons,
              ),
      ),
    );
  }
}

class AmountKeypad extends StatelessWidget {
  const AmountKeypad(this.press, {super.key});
  final ValueChanged<String> press;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final line in ['123', '456', '789', '.0<'])
        Row(
          children: [
            for (final key in line.split(''))
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: light,
                      foregroundColor: ink,
                      minimumSize: Size(
                        48,
                        MediaQuery.sizeOf(context).shortestSide >= 600
                            ? 68
                            : 51,
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () => press(key),
                    child: key == '<'
                        ? Icon(
                            Icons.backspace_outlined,
                            semanticLabel: context.l.erase,
                          )
                        : Text(key, style: title),
                  ),
                ),
              ),
          ],
        ),
    ],
  );
}

Widget pair(Widget left, Widget right) => LayoutBuilder(
  builder: (c, box) {
    final scale = MediaQuery.textScalerOf(c).scale(15) / 15;
    if (box.maxWidth < 292 * scale) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [left, gap, right],
      );
    }
    return Row(
      children: [
        Expanded(child: left),
        gap,
        Expanded(child: right),
      ],
    );
  },
);
Widget header(
  String text, {
  Widget? leading,
  Widget? action,
  bool fit = false,
}) => LayoutBuilder(
  builder: (c, box) {
    final label = Text(text, style: title.copyWith(color: Colors.white));
    final stacked =
        action != null &&
        action is! IconCircleButton &&
        box.maxWidth < 320 * MediaQuery.textScalerOf(c).scale(15) / 15;
    final row = Row(
      children: [
        ?leading,
        if (leading != null) gap,
        Expanded(
          child: fit ? FittedBox(fit: BoxFit.scaleDown, child: label) : label,
        ),
        if (!stacked && action != null) action,
      ],
    );
    if (!stacked) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [row, const SizedBox(height: 8), action],
    );
  },
);
