import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shop/constants.dart';
import 'package:shop/route/screen_export.dart';
import 'package:shop/screens/marketplace/chat_screen.dart';

class EntryPoint extends StatefulWidget {
  const EntryPoint({super.key});

  @override
  State<EntryPoint> createState() => _EntryPointState();
}

class _EntryPointState extends State<EntryPoint> {
  final List _pages = const [
    HomeScreen(),
    DiscoverScreen(),
    const ChatScreen(),
    ProfileScreen(),
  ];
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: Padding(
          padding: const EdgeInsetsDirectional.only(start: 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/logo/soqak_app_icon.png',
              height: 32,
              width: 32,
              fit: BoxFit.cover,
            ),
          ),
        ),
        leadingWidth: 44,
        centerTitle: false,
        title: Row(
          children: const [
            Text(
              'سوقك',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 20,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'إضافة إعلان',
            style: IconButton.styleFrom(
              backgroundColor: colorScheme.primary.withOpacity(0.08),
            ),
            onPressed: () {
              Navigator.pushNamed(context, addListingScreenRoute);
            },
            icon: const Icon(Icons.add_rounded),
          ),
          IconButton(
            tooltip: 'البحث',
            onPressed: () {
              Navigator.pushNamed(context, searchScreenRoute);
            },
            icon: SvgPicture.asset(
              "assets/icons/Search.svg",
              height: 24,
              colorFilter: ColorFilter.mode(
                  Theme.of(context).textTheme.bodyLarge!.color!,
                  BlendMode.srcIn),
            ),
          ),
          IconButton(
            tooltip: 'الإشعارات',
            onPressed: () {
              Navigator.pushNamed(context, notificationsScreenRoute);
            },
            icon: SvgPicture.asset(
              "assets/icons/Notification.svg",
              height: 24,
              colorFilter: ColorFilter.mode(
                  Theme.of(context).textTheme.bodyLarge!.color!,
                  BlendMode.srcIn),
            ),
          ),
        ],
      ),
      // body: _pages[_currentIndex],
      body: PageTransitionSwitcher(
        duration: const Duration(milliseconds: 260),
        transitionBuilder: (child, animation, secondAnimation) {
          return SharedAxisTransition(
            transitionType: SharedAxisTransitionType.scaled,
            animation: animation,
            secondaryAnimation: secondAnimation,
            child: child,
          );
        },
        child: _pages[_currentIndex],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Color(0x140F2942),
              blurRadius: 18,
              offset: Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              children: [
                _NavigationItem(
                  label: 'الرئيسية',
                  icon: Icons.storefront_outlined,
                  selectedIcon: Icons.storefront_rounded,
                  selected: _currentIndex == 0,
                  onTap: () => _selectPage(0),
                ),
                _NavigationItem(
                  label: 'الأقسام',
                  icon: Icons.category_outlined,
                  selectedIcon: Icons.category_rounded,
                  selected: _currentIndex == 1,
                  onTap: () => _selectPage(1),
                ),
                Expanded(
                  child: Center(
                    child: Material(
                      color: primaryColor,
                      shape: const CircleBorder(),
                      elevation: 4,
                      child: IconButton(
                        tooltip: 'إضافة إعلان',
                        color: Colors.white,
                        iconSize: 30,
                        onPressed: () => Navigator.pushNamed(
                          context,
                          addListingScreenRoute,
                        ),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ),
                  ),
                ),
                _NavigationItem(
                  label: 'المحادثات',
                  icon: Icons.chat_bubble_outline,
                  selectedIcon: Icons.chat_bubble_rounded,
                  selected: _currentIndex == 2,
                  onTap: () => _selectPage(2),
                ),
                _NavigationItem(
                  label: 'حسابي',
                  icon: Icons.person_outline,
                  selectedIcon: Icons.person_rounded,
                  selected: _currentIndex == 3,
                  onTap: () => _selectPage(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _selectPage(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final itemColor =
        selected ? colorScheme.primary : colorScheme.onSurfaceVariant;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? selectedIcon : icon,
              size: 23,
              color: itemColor,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: itemColor,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
