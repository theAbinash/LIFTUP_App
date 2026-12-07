import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/debug/dev_tools_page.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/feature/home/presentation/widgets/home_widget.dart'
    show HomeWidget;
import 'package:liftup/feature/profile/presentation/pages/profile_page.dart';
import 'package:liftup/feature/workout/presentation/pages/workout_page.dart'
    show WorkoutWidget;

class HomeLayoutPage extends StatefulWidget {
  const HomeLayoutPage({super.key});

  @override
  State<StatefulWidget> createState() => _HomeLayoutPage();
}

class _HomeLayoutPage extends State<HomeLayoutPage> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeWidget(
        onOpenWorkoutTab: () => setState(() => _currentIndex = 1),
        onOpenProfileTab: () => setState(() => _currentIndex = 2),
      ),
      const WorkoutWidget(),
      const ProfilePage(),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      floatingActionButton: kDebugMode
          ? FloatingActionButton(
              heroTag: 'debugBtn',
              backgroundColor: Colors.amber,
              child: const Icon(Icons.bug_report),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DevToolsPage()),
                );
              },
            )
          : null,
      bottomNavigationBar: Theme(
        data: Theme.of(context).copyWith(
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          backgroundColor: context.app.card,
          selectedItemColor: context.colors.primary,
          unselectedItemColor: context.app.textSecondary,
          items: [
            BottomNavigationBarItem(
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedHome01,
                size: 22,
                color: _currentIndex == 0
                    ? context.colors.primary
                    : context.app.textSecondary,
              ),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedDumbbell01,
                size: 22,
                color: _currentIndex == 1
                    ? context.colors.primary
                    : context.app.textSecondary,
              ),
              label: 'Workout',
            ),
            BottomNavigationBarItem(
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedUser,
                size: 22,
                color: _currentIndex == 2
                    ? context.colors.primary
                    : context.app.textSecondary,
              ),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
