import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/group_split_controller.dart';
import 'package:spendly/controllers/loan_controller.dart';
import 'package:spendly/core/bindings/auth_binding.dart';
import 'package:spendly/core/bindings/home_binding.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/res/routes/smooth_transition.dart';
import 'package:spendly/res/routes/views_routes.dart';
import 'package:spendly/screens/add_income_and_expense/income_expense_home.dart';
import 'package:spendly/screens/add_lend_borrow/add_loan_screen.dart';
import 'package:spendly/screens/add_lend_borrow/loan_detail_screen.dart';
import 'package:spendly/screens/add_lend_borrow/loan_list_screen.dart';
import 'package:spendly/screens/auth/otp_verification_screen.dart';
import 'package:spendly/screens/business/add_customer.dart';
import 'package:spendly/screens/business/business_home_view.dart';
import 'package:spendly/screens/business/business_profile_view.dart';
import 'package:spendly/screens/business/create_invoice.dart';
import 'package:spendly/screens/business/create_quotation.dart';
import 'package:spendly/screens/business/customer_detail.dart';
import 'package:spendly/screens/business/customers_list.dart';
import 'package:spendly/screens/business/edit_invoice.dart';
import 'package:spendly/screens/business/edit_quotation.dart';
import 'package:spendly/screens/business/inventory/add_product_screen.dart';
import 'package:spendly/screens/business/inventory/inventory_list_view.dart';
import 'package:spendly/screens/business/invoice_detail.dart';
import 'package:spendly/screens/business/invoice_list.dart';
import 'package:spendly/screens/business/quotation_detail.dart';
import 'package:spendly/screens/business/quotation_list.dart';
import 'package:spendly/screens/chat/chat_view.dart';
import 'package:spendly/screens/chat/message_view.dart';
import 'package:spendly/screens/group_split/add_group_split_screen.dart';
import 'package:spendly/screens/group_split/group_split_detail_screen.dart';
import 'package:spendly/screens/group_split/group_split_list_screen.dart';
import 'package:spendly/screens/home/views/profile_screens/app_settings_screen.dart';
import 'package:spendly/screens/home/views/profile_screens/need_help_screen.dart';
import 'package:spendly/screens/home/views/profile_screens/notifications_screen.dart';
import 'package:spendly/screens/premium/benefit_onboarding_screen.dart';
import 'package:spendly/screens/premium/premium_screen.dart';
import 'package:spendly/screens/splash_screen.dart';

const _kSmoothDuration = Duration(milliseconds: 300);
final _kSmoothTransition = SmoothPageTransition();

GetPage<dynamic> _smoothPage({
  required String name,
  required GetPageBuilder page,
  Bindings? binding,
}) {
  return GetPage(
    name: name,
    page: page,
    binding: binding,
    transitionDuration: _kSmoothDuration,
    customTransition: _kSmoothTransition,
  );
}

class AppRoutes {
  static List<GetPage<dynamic>> appRoutes() => [
        _smoothPage(
          name: RoutesName.splashScreen,
          page: () => DailyBachatSplashScreen(),
        ),
        _smoothPage(
          name: RoutesName.languageSelection,
          page: () => const LanguageSelectionScreen(),
        ),
        _smoothPage(
          name: RoutesName.welcomeView,
          page: () => const WelcomeScreen(),
        ),
        _smoothPage(
          name: RoutesName.loginView,
          page: () => const SignInScreen(),
          binding: AuthBinding(),
        ),
        _smoothPage(
          name: RoutesName.signupView,
          page: () => const SignUpScreen(),
          binding: AuthBinding(),
        ),
        _smoothPage(
          name: RoutesName.otpVerifyView,
          page: () => const OtpVerificationScreen(),
          binding: AuthBinding(),
        ),
        _smoothPage(
          name: RoutesName.forgotPasswordView,
          page: () => ForgotPasswordScreen(),
          binding: AuthBinding(),
        ),

        // Home & Profile
        _smoothPage(
          name: RoutesName.homeView,
          page: () => const HomeScreen(),
          binding: HomeBinding(),
        ),
        _smoothPage(
          name: RoutesName.profileView,
          page: () => ProfileScreen(
            myUser:
                Get.arguments is MyUser ? Get.arguments : MyUser.fromStorage(),
          ),
        ),

        // Income & Expense
        _smoothPage(
          name: RoutesName.expenseView,
          page: () => AddExpense(),
        ),
        _smoothPage(
          name: RoutesName.incomeView,
          page: () => AddIncome(),
        ),
        _smoothPage(
          name: RoutesName.viewAllExpenses,
          page: () => ViewAllExpense(),
        ),
        _smoothPage(
          name: RoutesName.categorywiseviewAllExpenses,
          page: () => CategorywiseViewAllExpense(),
        ),
        _smoothPage(
          name: RoutesName.viewAllIncome,
          page: () => ViewAllIncome(),
        ),
        _smoothPage(
          name: RoutesName.incomeExpenseHome,
          page: () => const IncomeExpenseHome(),
        ),

        // Lend & Borrow
        _smoothPage(
          name: RoutesName.addLendBorrowView,
          page: () {
            final args = Get.arguments;
            if (args is MyUser) {
              return LoansScreen(myUser: args);
            } else if (args is Map) {
              return LoansScreen(
                myUser: args['myUser'] ?? MyUser.fromStorage(),
              );
            } else {
              return LoansScreen(myUser: MyUser.fromStorage());
            }
          },
        ),
        _smoothPage(
          name: RoutesName.addLoanScreen,
          page: () {
            final args = Get.arguments;
            if (args is MyUser) {
              return AddLoanScreen(
                myUser: args,
                controller: Get.find<LoanController>(),
              );
            } else if (args is Map) {
              return AddLoanScreen(
                myUser: args['myUser'] ?? MyUser.fromStorage(),
                controller: args['controller'] ?? Get.find<LoanController>(),
                loan: args['loan'],
              );
            } else {
              return AddLoanScreen(
                myUser: MyUser.fromStorage(),
                controller: Get.find<LoanController>(),
              );
            }
          },
        ),
        _smoothPage(
          name: RoutesName.viewLoan,
          page: () {
            final args = Get.arguments;
            if (args is Map && args['loan'] != null) {
              return LoanDetailScreen(
                loan: args['loan'],
                controller: args['controller'] ?? Get.find<LoanController>(),
              );
            }
            return const Scaffold(
              body: Center(child: Text("Invalid Loan Arguments")),
            );
          },
        ),

        // Chat & Settings
        _smoothPage(
          name: RoutesName.chatListView,
          page: () => const ChatView(),
        ),
        _smoothPage(
          name: RoutesName.messageView,
          page: () => const MessageView(),
        ),
        _smoothPage(
          name: RoutesName.appSettingScreen,
          page: () => const AppSettingsScreen(),
        ),
        _smoothPage(
          name: RoutesName.notificationsScreen,
          page: () => const NotificationsScreen(),
        ),
        _smoothPage(
          name: RoutesName.needHelpScreen,
          page: () => const NeedHelpScreen(),
        ),
        _smoothPage(
          name: RoutesName.editProfile,
          page: () => EditProfileScreen(
            myUser:
                Get.arguments is MyUser ? Get.arguments : MyUser.fromStorage(),
          ),
        ),

        // Business Module
        _smoothPage(
          name: RoutesName.businessHome,
          page: () => const BusinessHomeView(),
        ),
        _smoothPage(
          name: RoutesName.businessProfile,
          page: () => const BusinessProfileView(),
        ),
        _smoothPage(
          name: RoutesName.customersList,
          page: () => const CustomersListView(),
        ),
        _smoothPage(
          name: RoutesName.addCustomer,
          page: () => const AddCustomerView(),
        ),
        _smoothPage(
          name: RoutesName.customerDetail,
          page: () {
            final args = Get.arguments;
            if (args is Map<String, dynamic>) {
              return CustomerDetailView(customer: args);
            } else if (args is Map) {
              return CustomerDetailView(
                customer: Map<String, dynamic>.from(args),
              );
            }
            return const Scaffold(
              body: Center(child: Text("Invalid Customer Arguments")),
            );
          },
        ),
        _smoothPage(
          name: RoutesName.createInvoice,
          page: () => const CreateInvoiceView(),
        ),
        _smoothPage(
          name: RoutesName.invoiceList,
          page: () => const InvoiceListView(),
        ),
        _smoothPage(
          name: RoutesName.editInvoice,
          page: () => const EditInvoiceView(),
        ),
        _smoothPage(
          name: RoutesName.createQuotation,
          page: () => const CreateQuotationView(),
        ),
        _smoothPage(
          name: RoutesName.quotationList,
          page: () => const QuotationListView(),
        ),
        _smoothPage(
          name: RoutesName.editQuotation,
          page: () => const EditQuotationView(),
        ),
        _smoothPage(
          name: RoutesName.viewQuotation,
          page: () => const QuotationDetailView(),
        ),
        _smoothPage(
          name: RoutesName.viewInvoice,
          page: () => const InvoiceDetailView(),
        ),
        _smoothPage(
          name: RoutesName.inventoryList,
          page: () => const InventoryListView(),
        ),
        _smoothPage(
          name: RoutesName.addProduct,
          page: () => const AddProductScreen(),
        ),
        _smoothPage(
          name: RoutesName.editProduct,
          page: () => AddProductScreen(productId: Get.arguments as String?),
        ),
        _smoothPage(
          name: RoutesName.premiumView,
          page: () => const PremiumScreen(),
        ),
        _smoothPage(
          name: RoutesName.benefitOnboarding,
          page: () => const BenefitOnboardingScreen(),
        ),

        // Group split routes
        _smoothPage(
          name: RoutesName.groupSplitList,
          page: () => const GroupSplitListScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => GroupSplitController());
          }),
        ),
        _smoothPage(
          name: RoutesName.addGroupSplit,
          page: () => const AddGroupSplitScreen(),
        ),
        _smoothPage(
          name: RoutesName.groupSplitDetail,
          page: () => GroupSplitDetailScreen(
            split: Get.arguments,
          ),
        ),
      ];
}
