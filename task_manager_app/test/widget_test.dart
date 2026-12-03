import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_manager_app/models/task.dart';
import 'package:task_manager_app/screens/task_home_screen.dart';
import 'package:task_manager_app/services/task_service.dart';

void main() {
  testWidgets('dashboard fits a mobile screen and opens its menu', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: TaskHomeScreen(taskService: _FakeTaskService())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Nothing on your list yet'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('Task Manager'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('task cards fit a narrow mobile layout', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: TaskHomeScreen(
          taskService: _FakeTaskService(
            tasks: [
              Task(
                id: 1,
                title: 'Prepare weekly project update',
                description:
                    'Collect the latest progress and share it with the team.',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Prepare weekly project update'), findsOneWidget);
    expect(find.byTooltip('Task actions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeTaskService extends TaskService {
  _FakeTaskService({this.tasks = const []});

  final List<Task> tasks;

  @override
  Future<List<Task>> getTasks() async => tasks;
}
