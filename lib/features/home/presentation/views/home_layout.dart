import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:my_classes/core/theme/app_colors.dart';
import 'package:my_classes/features/groups/domain/entities/group_entity.dart';
import 'package:my_classes/features/groups/presentation/cubits/groups_cubit.dart';
import 'package:my_classes/features/groups/presentation/cubits/groups_state.dart';
import 'widgets/today_schedule_widget.dart';
import 'widgets/weekly_calendar/weekly_calendar_widget.dart';

class HomeLayout extends StatelessWidget {
  const HomeLayout({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: BlocBuilder<GroupsCubit, GroupsState>(
            builder: (context, state) {
              if (state is GroupsInitial || state is GroupsLoading) {
                return const _HomeSkeleton();
              }
              if (state is GroupsSuccess) {
                return _HomeContent(groups: state.groups);
              }
              if (state is GroupActionSuccess ||
                  state is GroupActionFailure ||
                  state is GroupDeleteSuccess) {
                return _HomeContent(
                  groups: context.read<GroupsCubit>().currentGroups,
                );
              }
              if (state is GroupsFailure) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(state.errorMessage),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () =>
                            context.read<GroupsCubit>().getGroups(),
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                );
              }
              return const _HomeSkeleton();
            },
          ),
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.groups});

  final List<GroupEntity> groups;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TodayScheduleWidget(groups: groups),
          const SizedBox(height: 20),
          WeeklyCalendarWidget(groups: groups),
        ],
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text('جدول الأسبوع'), Text('8 مجموعات')],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surfaceColor,
                border: Border.all(color: AppColors.borderColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(
                    7,
                    (index) => SizedBox(
                      width: 100,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          children: [
                            const Text('الأحد'),
                            const Divider(),
                            const SizedBox(height: 16),
                            Container(
                              height: 56,
                              decoration: BoxDecoration(
                                color: AppColors.sessionBgColors[index],
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              height: 56,
                              decoration: BoxDecoration(
                                color:
                                    AppColors.sessionBgColors[(index + 1) %
                                        AppColors.sessionBgColors.length],
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
