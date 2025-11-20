import 'package:flutter_test/flutter_test.dart';
import 'package:marg/core/project_logic.dart';

void main() {
  group('CPM Calculations', () {
    test('Simple linear dependency', () {
      var t1 = Task(id: '1', name: 'A', duration: 3);
      var t2 = Task(id: '2', name: 'B', duration: 4, dependencies: ['1']);
      var t3 = Task(id: '3', name: 'C', duration: 2, dependencies: ['2']);
      
      var analyzer = ProjectAnalyzer([t1, t2, t3]);
      analyzer.calculateCPM();
      
      expect(analyzer.projectDuration, 9);
      expect(t3.earlyFinish, 9);
      expect(t1.isCritical, true);
      expect(t2.isCritical, true);
      expect(t3.isCritical, true);
    });

    test('Branching dependency', () {
      // A(3) -> B(4) -> D(2)
      // A(3) -> C(2) -> D(2)
      // Path 1: 3+4+2 = 9
      // Path 2: 3+2+2 = 7
      var tA = Task(id: 'A', name: 'A', duration: 3);
      var tB = Task(id: 'B', name: 'B', duration: 4, dependencies: ['A']);
      var tC = Task(id: 'C', name: 'C', duration: 2, dependencies: ['A']);
      var tD = Task(id: 'D', name: 'D', duration: 2, dependencies: ['B', 'C']);
      
      var analyzer = ProjectAnalyzer([tA, tB, tC, tD]);
      analyzer.calculateCPM();
      
      expect(analyzer.projectDuration, 9);
      expect(tB.isCritical, true);
      expect(tC.isCritical, false);
      expect(tC.slack, 2); // Can be delayed by 2 units (9-2-2 - 3 = 2)
    });
  });

  group('PERT Calculations', () {
    test('Expected Time Calculation', () {
      var t = Task(
        id: '1', 
        name: 'A', 
        optimisticTime: 2, 
        mostLikelyTime: 4, 
        pessimisticTime: 12 // (2 + 16 + 12)/6 = 30/6 = 5
      );
      expect(t.duration, 5);
      expect(t.variance, closeTo(2.777, 0.001)); // ((12-2)/6)^2 = (10/6)^2 = 2.777
    });
  });

  group('Crashing Logic', () {
    test('Basic Crashing', () {
      // A(3) -> B(4) -> C(2) = 9
      // A: Crash to 2, Cost 10
      // B: Crash to 2, Cost 5 (Cheaper)
      // C: Crash to 1, Cost 20
      var tA = Task(id: 'A', name: 'A', duration: 3, crashTime: 2, normalCost: 100, crashCost: 110); // Cost/unit = 10
      var tB = Task(id: 'B', name: 'B', duration: 4, crashTime: 2, normalCost: 100, crashCost: 110); // Cost/unit = 5
      var tC = Task(id: 'C', name: 'C', duration: 2, crashTime: 1, normalCost: 100, crashCost: 120); // Cost/unit = 20
      
      tB.dependencies = ['A'];
      tC.dependencies = ['B'];
      
      var analyzer = ProjectAnalyzer([tA, tB, tC]);
      analyzer.calculateCPM();
      expect(analyzer.projectDuration, 9);
      
      // Crash to 8
      var steps = analyzer.crashProject(8);
      expect(steps.length, 1);
      expect(steps.first['taskId'], 'B'); // B is cheapest
      expect(analyzer.projectDuration, 8);
      
      // Crash to 6
      steps = analyzer.crashProject(6);
      // Should crash B again (to 2), then A (to 2)
      expect(analyzer.projectDuration, 6);
      expect(tB.duration, 2);
      expect(tA.duration, 2);
    });
  });
}
