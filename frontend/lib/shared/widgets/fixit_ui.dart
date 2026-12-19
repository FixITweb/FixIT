import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Building blocks shared by every FixIT screen. Each one mirrors a component
/// of the web app (web/src/components), so the two apps feel the same.

// ---------------------------------------------------------------- helpers

/// A stable hue per category (same formula as the web app's categoryHue).
double categoryHue(String category) {
  var h = 0;
  for (final c in category.toLowerCase().codeUnits) {
    h = (h * 31 + c) % 360;
  }
  return h.toDouble();
}

LinearGradient categoryGradient(String category, {bool deep = false}) {
  final h = categoryHue(category);
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      HSLColor.fromAHSL(1, h, 0.42, deep ? 0.46 : 0.62).toColor(),
      HSLColor.fromAHSL(1, (h + 35) % 360, 0.5, deep ? 0.28 : 0.40).toColor(),
    ],
  );
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'[\s_]+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final a = parts[0][0];
  final b = parts.length > 1 ? parts[1][0] : '';
  return (a + b).toUpperCase();
}

String prettyName(String username) => username.replaceAll('_', ' ');

String formatMoney(num value) {
  final v = value.toDouble();
  return v == v.roundToDouble() ? '\$${v.toStringAsFixed(0)}' : '\$${v.toStringAsFixed(2)}';
}

String? formatDistance(double? km) {
  if (km == null || km.isNaN || km <= 0) return null;
  if (km < 1) return '${((km * 1000) / 50).round().clamp(1, 20) * 50} m';
  if (km < 10) return '${km.toStringAsFixed(1)} km';
  return '${km.round()} km';
}

String formatRating(double rating) => rating > 0 ? rating.toStringAsFixed(1) : 'New';

// ---------------------------------------------------------------- avatar

class FixAvatar extends StatelessWidget {
  final String name;
  final double size;
  const FixAvatar({super.key, required this.name, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final h = categoryHue(name);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HSLColor.fromAHSL(1, h, 0.45, 0.62).toColor(),
            HSLColor.fromAHSL(1, (h + 40) % 360, 0.45, 0.42).toColor(),
          ],
        ),
      ),
      child: Text(
        initialsOf(name),
        style: TextStyle(
          fontFamily: AppTheme.displayFont,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          fontSize: size * 0.38,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- badges

class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge({super.key, required this.status});

  static Color colorFor(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return FixColors.accepted;
      case 'completed':
        return FixColors.completed;
      case 'rejected':
        return FixColors.rejected;
      default:
        return FixColors.pending;
    }
  }

  static String labelFor(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return 'Accepted';
      case 'completed':
        return 'Completed';
      case 'rejected':
        return 'Declined';
      default:
        return 'Pending';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = colorFor(status);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: dark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(
            labelFor(status),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: dark ? Color.lerp(c, Colors.white, 0.35) : Color.lerp(c, Colors.black, 0.35),
            ),
          ),
        ],
      ),
    );
  }
}

class RatingPill extends StatelessWidget {
  final double rating;
  const RatingPill({super.key, required this.rating});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 15, color: FixColors.accent),
          const SizedBox(width: 2),
          Text(
            formatRating(rating),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: FixColors.ink),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- motion

/// Fades and slides a child in, staggered by [index] — like the web's cards.
class FadeSlideIn extends StatelessWidget {
  final int index;
  final Widget child;
  const FadeSlideIn({super.key, this.index = 0, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + (index.clamp(0, 8) * 45)),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 16), child: child),
      ),
      child: child,
    );
  }
}

/// Shrinks slightly while pressed, for tactile cards.
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _down ? 0.975 : 1,
      duration: const Duration(milliseconds: 120),
      child: Material(
        color: Colors.transparent,
        borderRadius: widget.borderRadius,
        child: InkWell(
          borderRadius: widget.borderRadius,
          onTap: widget.onTap,
          onHighlightChanged: (v) => setState(() => _down = v),
          child: widget.child,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- panels

/// The deep-ink hero panel with a teal glow, used at the top of main screens.
class HeroPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final BorderRadius borderRadius;
  const HeroPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 22),
    this.borderRadius = const BorderRadius.all(Radius.circular(28)),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [FixColors.heroFrom, FixColors.heroTo],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -70,
              right: -50,
              child: _Glow(color: FixColors.brandBright.withValues(alpha: 0.45), size: 220),
            ),
            Positioned(
              bottom: -90,
              left: 40,
              child: _Glow(color: const Color(0xFF34D399).withValues(alpha: 0.2), size: 200),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  final Color color;
  final double size;
  const _Glow({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const SectionCard({super.key, required this.child, this.padding = const EdgeInsets.all(18)});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: softShadow(context),
      ),
      child: child,
    );
  }
}

List<BoxShadow> softShadow(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  if (dark) return const [];
  return [
    BoxShadow(color: FixColors.ink.withValues(alpha: 0.04), blurRadius: 2, offset: const Offset(0, 1)),
    BoxShadow(color: FixColors.ink.withValues(alpha: 0.07), blurRadius: 18, offset: const Offset(0, 6), spreadRadius: -6),
  ];
}

class StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final List<Color> colors;
  final String? caption;
  const StatTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.colors,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SectionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(fontFamily: AppTheme.displayFont, fontSize: 26, fontWeight: FontWeight.w700, height: 1),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
          if (caption != null)
            Text(caption!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11.5)),
        ],
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;
  const EmptyView({super.key, required this.icon, required this.title, this.body, this.action});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(icon, size: 34, color: scheme.primary),
            ),
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(body!, textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4)),
            ],
            if (action != null) ...[const SizedBox(height: 22), action!],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- service card

class ServiceCardData {
  final String title;
  final String description;
  final String category;
  final double price;
  final double rating;
  final String workerName;
  final double? distanceKm;
  const ServiceCardData({
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    required this.rating,
    required this.workerName,
    this.distanceKm,
  });
}

/// Gradient-header service card, the same design as the web's ServiceCard.
class FixServiceCard extends StatelessWidget {
  final ServiceCardData data;
  final VoidCallback? onTap;
  const FixServiceCard({super.key, required this.data, this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dist = formatDistance(data.distanceKm);
    final worker = prettyName(data.workerName);
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: softShadow(context),
      ),
      child: PressableScale(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 92,
                decoration: BoxDecoration(gradient: categoryGradient(data.category)),
                child: Stack(
                  children: [
                    Positioned(
                      right: -6,
                      bottom: -22,
                      child: Text(
                        data.category.length >= 2 ? data.category.substring(0, 2).toUpperCase() : data.category.toUpperCase(),
                        style: TextStyle(
                          fontFamily: AppTheme.displayFont,
                          fontWeight: FontWeight.w700,
                          fontSize: 76,
                          height: 1,
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      right: 80,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            data.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                    Positioned(right: 12, top: 12, child: RatingPill(rating: data.rating)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5, height: 1.35),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        FixAvatar(name: worker, size: 30),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                worker,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                              ),
                              if (dist != null)
                                Row(
                                  children: [
                                    Icon(Icons.place_outlined, size: 13, color: scheme.onSurfaceVariant),
                                    const SizedBox(width: 2),
                                    Flexible(
                                      child: Text(
                                        '$dist away',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('from', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
                            Text(
                              formatMoney(data.price),
                              style: const TextStyle(fontFamily: AppTheme.displayFont, fontSize: 19, fontWeight: FontWeight.w700, height: 1.1),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- booking timeline

class BookingTimeline extends StatelessWidget {
  final String status;
  const BookingTimeline({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase();
    if (s == 'rejected') return const SizedBox.shrink();
    final reached = s == 'completed' ? 3 : (s == 'accepted' ? 2 : 1);
    final scheme = Theme.of(context).colorScheme;
    const labels = ['Requested', 'Accepted', 'Completed'];
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          _Dot(done: i < reached, label: '${i + 1}'),
          const SizedBox(width: 6),
          Flexible(
            flex: 0,
            child: Text(
              labels[i],
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: i < reached ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ),
          if (i < 2)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: i + 1 < reached ? 1 : 0),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 3,
                      backgroundColor: scheme.surfaceContainerHigh,
                      color: scheme.primary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final bool done;
  final String label;
  const _Dot({required this.done, required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? scheme.primary : scheme.surfaceContainerHigh,
      ),
      child: done
          ? Icon(Icons.check_rounded, size: 15, color: scheme.onPrimary)
          : Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: scheme.onSurfaceVariant)),
    );
  }
}

// ---------------------------------------------------------------- bottom nav

class FixNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String route;
  const FixNavItem(this.icon, this.selectedIcon, this.label, this.route);
}

/// Floating, rounded bottom bar like the web app's mobile navigation.
class FixBottomNav extends StatelessWidget {
  final int currentIndex;
  final List<FixNavItem> items;
  const FixBottomNav({super.key, required this.currentIndex, required this.items});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: scheme.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: (dark ? Colors.black : FixColors.ink).withValues(alpha: dark ? 0.5 : 0.14),
              blurRadius: 30,
              offset: const Offset(0, 12),
              spreadRadius: -8,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: NavigationBar(
            height: 66,
            backgroundColor: scheme.surface,
            selectedIndex: currentIndex,
            onDestinationSelected: (index) {
              if (index == currentIndex) return;
              Navigator.pushReplacementNamed(context, items[index].route);
            },
            destinations: [
              for (final item in items)
                NavigationDestination(
                  icon: Icon(item.icon),
                  selectedIcon: Icon(item.selectedIcon),
                  label: item.label,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- logo

class FixLogo extends StatelessWidget {
  final bool light;
  final double size;
  const FixLogo({super.key, this.light = false, this.size = 22});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size * 1.6,
          height: size * 1.6,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.55),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2DD4BF), Color(0xFF0F766E)],
            ),
            boxShadow: [BoxShadow(color: FixColors.brand.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6), spreadRadius: -6)],
          ),
          child: Icon(Icons.build_rounded, color: Colors.white, size: size * 0.85),
        ),
        SizedBox(width: size * 0.45),
        Flexible(child: Text.rich(
          TextSpan(
            text: 'Fix',
            children: [
              TextSpan(text: 'IT', style: TextStyle(color: light ? const Color(0xFF5EEAD4) : scheme.primary)),
            ],
          ),
          style: TextStyle(
            fontFamily: AppTheme.displayFont,
            fontWeight: FontWeight.w700,
            fontSize: size,
            letterSpacing: -0.5,
            color: light ? Colors.white : scheme.onSurface,
          ),
          maxLines: 1,
          overflow: TextOverflow.fade,
          softWrap: false,
        )),
      ],
    );
  }
}

/// Round icon button used in screen headers (bell, filters, theme).
class HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int badge;
  const HeaderIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed, this.badge = 0});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: scheme.surface,
            foregroundColor: scheme.onSurface,
            fixedSize: const Size.square(44),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          icon: Icon(icon, size: 22),
        ),
        if (badge > 0)
          Positioned(
            right: 2,
            top: 2,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.error,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: scheme.surface, width: 2),
              ),
              child: Text(badge > 9 ? '9+' : '$badge', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------- profile

String formatMonthDay(DateTime d, {bool year = true}) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return year ? '${months[d.month - 1]} ${d.day}, ${d.year}' : '${months[d.month - 1]} ${d.day}';
}

/// Dark hero card at the top of both profile screens.
class ProfileHero extends StatelessWidget {
  final String name;
  final String role;
  final DateTime memberSince;
  final List<Widget> chips;
  const ProfileHero({super.key, required this.name, required this.role, required this.memberSince, this.chips = const []});

  @override
  Widget build(BuildContext context) {
    final display = prettyName(name);
    return HeroPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white24, width: 2)),
                child: FixAvatar(name: display, size: 64),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(display, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: AppTheme.brandHeaderTitleStyle.copyWith(fontSize: 24)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2DD4BF).withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(role == 'worker' ? 'Technician' : 'Customer',
                              style: const TextStyle(color: Color(0xFF5EEAD4), fontWeight: FontWeight.w700, fontSize: 12)),
                        ),
                        Text('Joined ${formatMonthDay(memberSince)}',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(children: [for (var i = 0; i < chips.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: chips[i])]]),
          ],
        ],
      ),
    );
  }
}

/// A small stat inside [ProfileHero], e.g. "4.8 · Rating".
class HeroStat extends StatelessWidget {
  final String value;
  final String label;
  const HeroStat({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: const TextStyle(fontFamily: AppTheme.displayFont, color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11.5)),
        ],
      ),
    );
  }
}

class MenuGroup extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  const MenuGroup({super.key, this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
            child: Text(title!.toUpperCase(),
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
          ),
        SectionCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(indent: 64, endIndent: 16, color: scheme.outlineVariant.withValues(alpha: 0.7)),
              children[i],
            ],
          ]),
        ),
      ],
    );
  }
}

class MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool danger;
  const MenuTile({super.key, required this.icon, required this.title, this.subtitle, this.onTap, this.trailing, this.danger = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = danger ? scheme.error : scheme.primary;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: danger ? scheme.error.withValues(alpha: 0.1) : scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: danger ? scheme.error : scheme.onSurface)),
      subtitle: subtitle == null ? null : Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
      trailing: trailing ?? (onTap == null || danger ? null : Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant)),
    );
  }
}

/// Asks before signing out; returns true when the user confirms.
Future<bool> confirmSignOut(BuildContext context) async {
  final scheme = Theme.of(context).colorScheme;
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text("You'll need to sign in again to see your bookings."),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
          onPressed: () => Navigator.pop(d, true),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );
  return ok == true;
}
