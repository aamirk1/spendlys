import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/payment_controller.dart';
import 'package:spendly/controllers/sign_in_controller.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/screens/business/business_home_view.dart';
import 'package:spendly/screens/home/views/main_screen.dart';
import 'package:spendly/screens/home/views/profile_screens/profile_screen.dart';
import 'package:spendly/screens/home/widgets/radial_menu.dart';
import 'package:spendly/screens/ledger/ledger_screen.dart';
import 'package:spendly/widgets/app_guide_overlay.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final MyUser myUser;
  int index = 0;

  final GlobalKey _fabKey = GlobalKey();
  final GlobalKey _bottomNavKey = GlobalKey();
  final GlobalKey<BusinessHomeViewState> _businessKey =
      GlobalKey<BusinessHomeViewState>();
  final GlobalKey<LedgerScreenState> _ledgerKey =
      GlobalKey<LedgerScreenState>();

  late final List<Widget> screens;
  late final AnimationController _tabAnimController;
  late final Animation<double> _tabFade;
  late final Animation<Offset> _tabSlide;

  @override
  void initState() {
    super.initState();

    // Resolve arguments safely
    final args = Get.arguments;
    if (args is MyUser) {
      myUser = args;
    } else if (args is Map) {
      myUser = args['myUser'] is MyUser ? args['myUser'] : MyUser.fromStorage();
      if (args['index'] != null) {
        index = args['index'];
      }
    } else {
      myUser = MyUser.fromStorage();
    }

    _tabAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: 1.0,
    );
    _tabFade = CurvedAnimation(
      parent: _tabAnimController,
      curve: Curves.easeOutCubic,
    );
    _tabSlide = Tween<Offset>(
      begin: const Offset(0.02, 0.0),
      end: Offset.zero,
    ).animate(_tabFade);

    // Always check premium status on home screen load
    final paymentController = Get.put(PaymentController());
    paymentController.checkPremiumStatus();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Trigger background silent login and sync asynchronously
      final signInController = Get.find<SignInController>();
      signInController.performBackgroundSilentLogin();
    });

    screens = [
      MainScreen(
        myUser: myUser,
        onSwitchTab: _switchTab,
        fabKey: _fabKey,
        bottomNavKey: _bottomNavKey,
        autoShowGuide: index == 0,
      ),
      BusinessHomeView(key: _businessKey),
      LedgerScreen(key: _ledgerKey, myUser: myUser),
      ProfileScreen(myUser: myUser),
    ];
  }

  @override
  void dispose() {
    AppGuideTour.dismiss();
    _tabAnimController.dispose();
    super.dispose();
  }

  void _switchTab(int newIndex) {
    if (newIndex == index) return;
    AppGuideTour.dismiss();
    setState(() {
      index = newIndex;
    });
    _tabAnimController.forward(from: 0.0);
    if (newIndex == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _businessKey.currentState?.showGuideIfFirstTime();
      });
    } else if (newIndex == 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _ledgerKey.currentState?.showGuideIfFirstTime();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          key: _bottomNavKey,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 20,
                offset: Offset(0, -5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            child: BottomNavigationBar(
              onTap: _switchTab,
              currentIndex: index,
              showSelectedLabels: true,
              showUnselectedLabels: true,
              selectedItemColor: Theme.of(context).colorScheme.primary,
              unselectedItemColor: Theme.of(context).disabledColor,
              elevation: 0,
              backgroundColor: Theme.of(context).cardColor,
              type: BottomNavigationBarType.fixed,
              items: [
                BottomNavigationBarItem(
                  icon: const Icon(CupertinoIcons.house),
                  activeIcon: const Icon(CupertinoIcons.house_fill),
                  label: 'home'.tr,
                ),
                BottomNavigationBarItem(
                  icon: const Icon(CupertinoIcons.briefcase),
                  activeIcon: const Icon(CupertinoIcons.briefcase_fill),
                  label: 'business'.tr,
                ),
                BottomNavigationBarItem(
                  icon: const Icon(CupertinoIcons.list_bullet),
                  activeIcon: const Icon(CupertinoIcons.list_bullet_indent),
                  label: 'ledger'.tr,
                ),
                BottomNavigationBarItem(
                  icon: const Icon(CupertinoIcons.person),
                  activeIcon: const Icon(CupertinoIcons.person_fill),
                  label: 'profile'.tr,
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        key: _fabKey,
        heroTag: null,
        onPressed: () {
          _showActionSheet(context);
        },
        shape: const CircleBorder(),
        elevation: 8,
        child: Builder(builder: (context) {
          final cs = Theme.of(context).colorScheme;
          return Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [cs.tertiary, cs.secondary, cs.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(CupertinoIcons.add, color: Colors.white, size: 30),
          );
        }),
      ),
      body: FadeTransition(
        opacity: _tabFade,
        child: SlideTransition(
          position: _tabSlide,
          child: IndexedStack(
            index: index,
            children: screens,
          ),
        ),
      ),
    );
  }

  void _showActionSheet(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: "Dismiss",
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (context, anim1, anim2) {
        return RadialMenuOverlay(myUser: myUser);
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return FadeTransition(
          opacity: anim1,
          child: child,
        );
      },
    );
  }
}
