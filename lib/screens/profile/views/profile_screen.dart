import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:shop/components/list_tile/divider_list_tile.dart';
import 'package:shop/constants.dart';
import 'package:shop/route/screen_export.dart';
import 'package:shop/services/marketplace_state.dart';
import 'package:shop/services/supabase_service.dart';
import 'package:shop/services/local_database.dart';

import 'components/profile_card.dart';
import 'components/profile_menu_item_list_tile.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.currentUser;
    final displayEmail = user?.email;
    final displayName = user?.userMetadata?['name'] as String?;
    return Scaffold(
      body: ListView(
        children: [
          ProfileCard(
            name: displayName ??
                (displayEmail == null ? "زائر" : displayEmail.split('@').first),
            email: displayEmail ?? "سجّل الدخول لمزامنة حسابك",
            imageSrc: "",
            // proLableText: "Sliver",
            // isPro: true, if the user is pro
            press: () {
              Navigator.pushNamed(context, userInfoScreenRoute);
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: defaultPadding),
            child: Text(
              "الحساب",
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          const SizedBox(height: defaultPadding / 2),
          ProfileMenuListTile(
            text: "إعلاناتي",
            svgSrc: "assets/icons/Product.svg",
            press: () {
              Navigator.pushNamed(context, myListingsScreenRoute);
            },
          ),
          ProfileMenuListTile(
            text: "المحادثات",
            svgSrc: "assets/icons/Chat.svg",
            press: () {
              Navigator.pushNamed(context, chatScreenRoute);
            },
          ),
          if (SupabaseService.isConfigured)
            FutureBuilder<bool>(
              future: SupabaseService.hasStaffAccess,
              builder: (context, snapshot) {
                if (snapshot.data != true) return const SizedBox.shrink();
                return ProfileMenuListTile(
                  text: "لوحة المشرف",
                  svgSrc: "assets/icons/Preferences.svg",
                  press: () {
                    Navigator.pushNamed(context, adminDashboardScreenRoute);
                  },
                );
              },
            ),
          ProfileMenuListTile(
            text: "المفضلة",
            svgSrc: "assets/icons/Wishlist.svg",
            press: () {
              Navigator.pushNamed(context, bookmarkScreenRoute);
            },
          ),
          ProfileMenuListTile(
            text: "العناوين",
            svgSrc: "assets/icons/Address.svg",
            press: () {
              Navigator.pushNamed(context, addressesScreenRoute);
            },
          ),
          ProfileMenuListTile(
            text: "خدمات سوقك المدفوعة",
            svgSrc: "assets/icons/Preferences.svg",
            press: () {
              Navigator.pushNamed(context, paidServicesScreenRoute);
            },
          ),
          const SizedBox(height: defaultPadding),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: defaultPadding, vertical: defaultPadding / 2),
            child: Text(
              "التخصيص",
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          FutureBuilder<bool>(
            future: LocalDatabase.instance
                .getSettingBool('notifications.messages', defaultValue: true),
            builder: (context, snapshot) {
              final enabled = snapshot.data ?? true;
              return DividerListTileWithTrilingText(
                svgSrc: "assets/icons/Notification.svg",
                title: "الإشعارات",
                trilingText: enabled ? "مفعّلة" : "متوقف",
                press: () async {
                  await Navigator.pushNamed(
                    context,
                    enableNotificationScreenRoute,
                  );
                },
              );
            },
          ),
          ProfileMenuListTile(
            text: "التفضيلات",
            svgSrc: "assets/icons/Preferences.svg",
            press: () {
              Navigator.pushNamed(context, preferencesScreenRoute);
            },
          ),
          const SizedBox(height: defaultPadding),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: defaultPadding, vertical: defaultPadding / 2),
            child: Text(
              "الإعدادات",
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          ProfileMenuListTile(
            text: "اللغة",
            svgSrc: "assets/icons/Language.svg",
            press: () {
              Navigator.pushNamed(context, selectLanguageScreenRoute);
            },
          ),
          ProfileMenuListTile(
            text: "الموقع",
            svgSrc: "assets/icons/Location.svg",
            press: () {
              Navigator.pushNamed(context, addressesScreenRoute);
            },
          ),
          const SizedBox(height: defaultPadding),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: defaultPadding, vertical: defaultPadding / 2),
            child: Text(
              "المساعدة والدعم",
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          ProfileMenuListTile(
            text: "احصل على المساعدة",
            svgSrc: "assets/icons/Help.svg",
            press: () {
              Navigator.pushNamed(context, getHelpScreenRoute);
            },
          ),
          ProfileMenuListTile(
            text: "الأسئلة الشائعة",
            svgSrc: "assets/icons/FAQ.svg",
            press: () {
              Navigator.pushNamed(context, getHelpScreenRoute);
            },
            isShowDivider: false,
          ),
          const SizedBox(height: defaultPadding),

          // Log Out
          ListTile(
            onTap: () async {
              final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('تسجيل الخروج؟'),
                      content: const Text(
                        'سيتم إنهاء الجلسة الحالية على هذا الجهاز.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('إلغاء'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('تسجيل الخروج'),
                        ),
                      ],
                    ),
                  ) ??
                  false;
              if (!confirmed || !context.mounted) return;
              if (SupabaseService.isConfigured) {
                await SupabaseService.signOut();
                if (!context.mounted) return;
                await MarketplaceScope.of(context).clearSignedInUserData();
                if (!context.mounted) return;
              }
              Navigator.pushNamedAndRemoveUntil(
                context,
                logInScreenRoute,
                (route) => false,
              );
            },
            minLeadingWidth: 24,
            leading: SvgPicture.asset(
              "assets/icons/Logout.svg",
              height: 24,
              width: 24,
              colorFilter: const ColorFilter.mode(
                errorColor,
                BlendMode.srcIn,
              ),
            ),
            title: const Text(
              "تسجيل الخروج",
              style: TextStyle(color: errorColor, fontSize: 14, height: 1),
            ),
          )
        ],
      ),
    );
  }
}
