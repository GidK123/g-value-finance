import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/routing/app_routes.dart';
import 'core/routing/admin_route_guard.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/signup_screen.dart';
import 'features/auth/presentation/forgot_password_screen.dart';
import 'features/auth/presentation/request_access_screen.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/accounts/presentation/accounts_screen.dart';
import 'features/accounts/presentation/account_details_screen.dart';
import 'features/accounts/presentation/account_statement_screen.dart';
import 'features/transactions/presentation/transactions_screen.dart';
import 'features/profile/presentation/profile_screen.dart';
import 'features/payments/presentation/deposit_screen.dart';
import 'features/payments/presentation/withdraw_screen.dart';
import 'features/payments/presentation/move_money_screen.dart';
import 'features/loans/presentation/loans_screen.dart';
import 'features/loans/presentation/loan_apply_screen.dart';
import 'features/loans/presentation/loan_calculator_screen.dart';
import 'features/loans/presentation/my_loans_screen.dart';
import 'features/loans/presentation/loan_payment_screen.dart';
import 'features/investments/presentation/investments_screen.dart';
import 'features/investments/presentation/investment_apply_screen.dart';
import 'features/investments/presentation/investment_calculator_screen.dart';
import 'features/investments/presentation/my_investments_screen.dart';
import 'features/services/presentation/service_screens.dart';
import 'features/services/presentation/help_support_screens.dart';
import 'features/services/presentation/legal_documents_screen.dart';

class GValueApp extends ConsumerWidget {
  const GValueApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'G-Value Siti Finance',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: kIsWeb && Uri.base.path == AppRoutes.admin
          ? AppRoutes.admin
          : AppRoutes.login,
      routes: {
        AppRoutes.login: (_) => const LoginScreen(),
        AppRoutes.signup: (_) => const SignUpScreen(),
        AppRoutes.forgotPassword: (_) => const ForgotPasswordScreen(),
        AppRoutes.requestAccess: (_) => const RequestAccessScreen(),
        AppRoutes.home: (_) => const HomeScreen(),
        AppRoutes.accounts: (_) => const AccountsScreen(),
        AppRoutes.accountDetails: (_) => const AccountDetailsScreen(),
        AppRoutes.accountStatement: (_) => const AccountStatementScreen(),
        AppRoutes.transactions: (_) => const TransactionsScreen(),
        AppRoutes.profile: (_) => const ProfileScreen(),
        AppRoutes.deposit: (_) => const DepositScreen(),
        AppRoutes.withdraw: (_) => const WithdrawScreen(),
        AppRoutes.moveMoney: (_) => const MoveMoneyScreen(),
        AppRoutes.loans: (_) => const LoansScreen(),
        AppRoutes.loanApply: (_) => const LoanApplyScreen(),
        AppRoutes.loanCalculator: (_) => const LoanCalculatorScreen(),
        AppRoutes.myLoans: (_) => const MyLoansScreen(),
        AppRoutes.loanPayment: (_) => const LoanPaymentScreen(),
        AppRoutes.investments: (_) => const InvestmentsScreen(),
        AppRoutes.investmentApply: (_) => const InvestmentApplyScreen(),
        AppRoutes.investmentCalculator: (_) =>
            const InvestmentCalculatorScreen(),
        AppRoutes.myInvestments: (_) => const MyInvestmentsScreen(),
        AppRoutes.shares: (_) => const SharesScreen(),
        AppRoutes.airtime: (_) => const AirtimeDataScreen(),
        AppRoutes.ecg: (_) => const EcgCreditScreen(),
        AppRoutes.hirePurchase: (_) => const HirePurchaseScreen(),
        AppRoutes.insurance: (_) => const InsuranceScreen(),
        AppRoutes.help: (_) => const HelpScreen(),
        AppRoutes.ussd: (_) => const UssdScreen(),
        AppRoutes.contact: (_) => const ContactScreen(),
        AppRoutes.privacyPolicy: (_) => const PrivacyPolicyScreen(),
        AppRoutes.terms: (_) => const TermsScreen(),
        AppRoutes.admin: (_) => const AdminRouteGuard(),
      },
    );
  }
}
