import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marg/main.dart';

void main() {
  testWidgets('Add task and verify dashboard', (WidgetTester tester) async {
    // Set a large enough screen size
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;

    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that we start with no tasks
    expect(find.text('No tasks added. Start by adding a task.'), findsOneWidget);

    // Tap the add button (Text 'Add Task' on macOS/iOS, Icon on Android)
    // Since we are running on Mac host, it likely shows the Cupertino button
    if (find.text('Add Task').evaluate().isNotEmpty) {
      await tester.tap(find.text('Add Task'));
    } else {
      await tester.tap(find.byIcon(Icons.add));
    }
    await tester.pumpAndSettle();

    // Verify we are on the task input screen
    expect(find.text('New Task'), findsOneWidget);

    // Enter task details
    if (find.byType(CupertinoTextField).evaluate().isNotEmpty) {
      // iOS/Mac
      await tester.enterText(find.byType(CupertinoTextField).at(0), 'Task A'); // Name
      await tester.enterText(find.byType(CupertinoTextField).at(2), '5'); // Most Likely (Opt, Most, Pess) -> index 1, 2, 3?
      // Layout: Name (0), Opt (1), Most (2), Pess (3)
    } else {
      // Android
      await tester.enterText(find.widgetWithText(TextFormField, 'Task Name'), 'Task A');
      await tester.enterText(find.widgetWithText(TextFormField, 'Most Likely (m)'), '5');
    }

    // Save
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Verify task is added to dashboard
    expect(find.text('Task A'), findsOneWidget);
    expect(find.text('Duration: 5.0 | Deps: 0'), findsOneWidget);
    
    // Tap analyze
    await tester.tap(find.byIcon(Icons.analytics));
    await tester.pumpAndSettle();
    
    // Verify analysis screen
    expect(find.text('Project Analysis'), findsOneWidget);
    expect(find.text('5.00 units'), findsOneWidget); // Duration
    expect(find.text('Task A'), findsOneWidget); // Critical path

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });
}
