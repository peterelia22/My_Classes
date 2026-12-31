import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_classes/core/helpers/build_snack_bar.dart';
import 'package:my_classes/core/theme/app_colors.dart';
import 'package:my_classes/core/theme/app_text_styles.dart';
import 'package:my_classes/features/auth/profile/presentation/cubits/account_cubit.dart';
import 'package:skeletonizer/skeletonizer.dart';

class AccountView extends StatelessWidget {
  const AccountView({super.key});

  @override
  Widget build(BuildContext context) {
    return const _AccountViewBody();
  }
}

class _AccountViewBody extends StatelessWidget {
  const _AccountViewBody();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AccountCubit, AccountState>(
      listener: (context, state) {
        if (state is AccountFailure) {
          buildSnackBar(
            context: context,
            title: 'خطأ',
            message: state.errorMessage,
            contentType: ContentType.failure,
          );
        }
      },
      builder: (context, state) {
        final user = switch (state) {
          AccountLoaded(:final user) => user,
          AccountSigningOut(:final user) => user,
          _ => null,
        };
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('الحساب'),
          ),
          body: Skeletonizer(
            enabled: state is AccountLoading || state is AccountSigningOut,
            child: user == null
                ? state is AccountFailure
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  state.errorMessage,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton(
                                  onPressed: () => context
                                      .read<AccountCubit>()
                                      .loadAccount(),
                                  child: const Text('إعادة المحاولة'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.expand()
                : SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(
                            Icons.account_circle_outlined,
                            size: 88,
                            color: AppColors.primaryColor,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            user.email.isEmpty ? 'حساب التطبيق' : user.email,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.titleLarge.copyWith(
                              color: AppColors.textPrimaryColor,
                            ),
                          ),
                          const SizedBox(height: 32),
                          Text(
                            'معرّف المستخدم (UID)',
                            style: AppTextStyles.titleMedium.copyWith(
                              color: AppColors.textPrimaryColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            user.uId,
                            textDirection: TextDirection.ltr,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondaryColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: user.uId),
                              );
                              if (!context.mounted) return;
                              buildSnackBar(
                                context: context,
                                title: 'تم النسخ',
                                message: 'تم نسخ UID إلى الحافظة',
                                contentType: ContentType.success,
                              );
                            },
                            icon: const Icon(Icons.copy),
                            label: const Text('نسخ UID'),
                          ),
                          const Spacer(),
                          FilledButton.icon(
                            onPressed: () =>
                                context.read<AccountCubit>().signOut(),
                            icon: const Icon(Icons.logout),
                            label: const Text('تسجيل الخروج'),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
