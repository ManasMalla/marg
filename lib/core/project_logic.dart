import 'dart:math';

/// Represents a single task in the project.
class Task {
  String id;
  String name;

  // CPM Duration (or Expected Time for PERT)
  double duration;

  // PERT Estimates
  double? optimisticTime;
  double? mostLikelyTime;
  double? pessimisticTime;

  // Crashing Data
  double? crashTime;
  double? crashCost;
  double? normalCost;

  // Dependencies (Task IDs)
  List<String> dependencies;

  // Calculated fields
  double earlyStart = 0;
  double earlyFinish = 0;
  double lateStart = 0;
  double lateFinish = 0;
  double slack = 0;
  bool isCritical = false;

  Task({
    required this.id,
    required this.name,
    this.duration = 0,
    this.optimisticTime,
    this.mostLikelyTime,
    this.pessimisticTime,
    this.crashTime,
    this.crashCost,
    this.normalCost,
    this.dependencies = const [],
  }) {
    if (optimisticTime != null &&
        mostLikelyTime != null &&
        pessimisticTime != null) {
      // Calculate Expected Time (Te) for PERT
      duration = (optimisticTime! + 4 * mostLikelyTime! + pessimisticTime!) / 6;
    }
  }

  double get variance {
    if (optimisticTime != null && pessimisticTime != null) {
      return pow((pessimisticTime! - optimisticTime!) / 6, 2).toDouble();
    }
    return 0.0;
  }

  double get crashCostPerUnit {
    if (crashCost != null && normalCost != null && crashTime != null) {
      double timeDiff = duration - crashTime!;
      if (timeDiff <= 0)
        return double.infinity; // Cannot crash further or invalid
      return (crashCost! - normalCost!) / timeDiff;
    }
    return 0.0;
  }
}

class ProjectAnalyzer {
  List<Task> tasks;
  double indirectCostPerUnitTime;

  ProjectAnalyzer(this.tasks, {this.indirectCostPerUnitTime = 0});

  List<String> logs = [];

  void _log(String message) {
    logs.add(message);
    // print(message); // Optional: print to debug console
  }

  /// Calculates Early Start, Early Finish, Late Start, Late Finish, Slack, and Critical Path.
  void calculateCPM() {
    logs.clear();
    _log('--- Starting CPM Calculation ---');

    // Reset calculated values
    for (var task in tasks) {
      task.earlyStart = 0;
      task.earlyFinish = 0;
      task.lateStart = 0;
      task.lateFinish = 0;
      task.slack = 0;
      task.isCritical = false;
    }

    // Forward Pass
    _log('Step 1: Forward Pass (Calculating Early Start & Finish)');
    List<Task> sortedTasks = _topologicalSort();

    for (var task in sortedTasks) {
      double maxPrevEF = 0;
      List<String> depNames = [];
      for (var depId in task.dependencies) {
        var depTask = tasks.firstWhere((t) => t.id == depId);
        depNames.add('${depTask.name}(EF=${depTask.earlyFinish})');
        if (depTask.earlyFinish > maxPrevEF) {
          maxPrevEF = depTask.earlyFinish;
        }
      }
      task.earlyStart = maxPrevEF;
      task.earlyFinish = task.earlyStart + task.duration;

      _log(
        'Task ${task.name}: Dependencies=[${depNames.join(', ')}] -> ES=max(EF_deps)=$maxPrevEF, EF=$maxPrevEF+${task.duration}=${task.earlyFinish}',
      );
    }

    double projectDuration = sortedTasks.map((t) => t.earlyFinish).fold(0, max);
    _log('Project Duration (max EF): $projectDuration');

    // Backward Pass
    _log('Step 2: Backward Pass (Calculating Late Start & Finish)');
    for (var task in sortedTasks.reversed) {
      // Find tasks that depend on this task
      var successors = tasks.where((t) => t.dependencies.contains(task.id));

      if (successors.isEmpty) {
        task.lateFinish = projectDuration;
        _log(
          'Task ${task.name}: No successors -> LF=ProjectDuration=$projectDuration',
        );
      } else {
        double minSuccLS = double.infinity;
        List<String> succNames = [];
        for (var succ in successors) {
          succNames.add('${succ.name}(LS=${succ.lateStart})');
          if (succ.lateStart < minSuccLS) {
            minSuccLS = succ.lateStart;
          }
        }
        task.lateFinish = minSuccLS;
        _log(
          'Task ${task.name}: Successors=[${succNames.join(', ')}] -> LF=min(LS_succ)=$minSuccLS',
        );
      }
      task.lateStart = task.lateFinish - task.duration;
      task.slack = task.lateStart - task.earlyStart;
      _log(
        'Task ${task.name}: LS=${task.lateFinish}-${task.duration}=${task.lateStart}, Slack=${task.lateStart}-${task.earlyStart}=${task.slack}',
      );

      // Use a small epsilon for float comparison
      if (task.slack.abs() < 0.0001) {
        task.isCritical = true;
        _log('Task ${task.name} is CRITICAL');
      }
    }
    _log('--- CPM Calculation Complete ---');
  }

  List<Task> _topologicalSort() {
    List<Task> result = [];
    Set<String> visited = {};
    Set<String> tempVisited = {};

    void visit(Task task) {
      if (tempVisited.contains(task.id)) throw Exception("Cycle detected");
      if (!visited.contains(task.id)) {
        tempVisited.add(task.id);
        for (var depId in task.dependencies) {
          var depTask = tasks.firstWhere(
            (t) => t.id == depId,
            orElse: () => throw Exception("Dependency $depId not found"),
          );
          visit(depTask);
        }
        visited.add(task.id);
        tempVisited.remove(task.id);
        result.add(task);
      }
    }

    for (var task in tasks) {
      if (!visited.contains(task.id)) {
        visit(task);
      }
    }
    return result;
  }

  double get projectDuration {
    if (tasks.isEmpty) return 0;
    return tasks.map((t) => t.earlyFinish).fold(0, max);
  }

  List<Task> get criticalPath {
    return tasks.where((t) => t.isCritical).toList();
  }

  /// PERT: Calculate Probability of completing by [targetTime]
  double calculateProbability(double targetTime) {
    _log('--- Starting PERT Analysis ---');
    _log('Target Time: $targetTime');

    double pathVariance = 0;
    List<String> criticalTaskNames = [];
    for (var task in criticalPath) {
      pathVariance += task.variance;
      criticalTaskNames.add(
        '${task.name}(v=${task.variance.toStringAsFixed(2)})',
      );
    }
    _log('Critical Path Tasks: ${criticalTaskNames.join(', ')}');
    _log('Total Path Variance: $pathVariance');

    if (pathVariance == 0) {
      _log('Variance is 0, probability is deterministic.');
      return 1.0; // Deterministic if no variance
    }

    double pathStdDev = sqrt(pathVariance);
    _log('Path Std Dev: sqrt($pathVariance) = $pathStdDev');

    double zScore = (targetTime - projectDuration) / pathStdDev;
    _log('Z-Score: ($targetTime - $projectDuration) / $pathStdDev = $zScore');

    double prob = _zScoreToProbability(zScore);
    _log('Probability: ${(prob * 100).toStringAsFixed(2)}%');
    return prob;
  }

  double _zScoreToProbability(double z) {
    // Approximation of the cumulative standard normal distribution
    return 0.5 * (1 + _erf(z / sqrt(2)));
  }

  double _erf(double x) {
    // constants
    double a1 = 0.254829592;
    double a2 = -0.284496736;
    double a3 = 1.421413741;
    double a4 = -1.453152027;
    double a5 = 1.061405429;
    double p = 0.3275911;

    // Save the sign of x
    int sign = 1;
    if (x < 0) {
      sign = -1;
    }
    x = x.abs();

    // A&S formula 7.1.26
    double t = 1.0 / (1.0 + p * x);
    double y =
        1.0 -
        (((((a5 * t + a4) * t) + a3) * t + a2) * t + a1) * t * exp(-x * x);

    return sign * y;
  }

  /// Crashing: Reduce project duration to [targetDuration] by crashing tasks with lowest cost.
  /// Returns a list of steps taken (Task ID, cost added, time reduced).
  List<Map<String, dynamic>> crashProject(double targetDuration) {
    _log('--- Starting Crashing Analysis ---');
    _log('Target Duration: $targetDuration');

    List<Map<String, dynamic>> crashSteps = [];

    // Ensure base CPM is calculated
    calculateCPM();

    while (projectDuration > targetDuration) {
      _log('Current Duration: $projectDuration > Target: $targetDuration');

      // 1. Get critical path tasks that can still be crashed
      var criticalTasks = criticalPath
          .where((t) => (t.crashTime != null) && (t.duration > t.crashTime!))
          .toList();

      if (criticalTasks.isEmpty) {
        _log('No more critical tasks can be crashed.');
        break; // Cannot crash further
      }

      // 2. Find task with min crash cost per unit
      criticalTasks.sort(
        (a, b) => a.crashCostPerUnit.compareTo(b.crashCostPerUnit),
      );
      var taskToCrash = criticalTasks.first;
      _log(
        'Candidate for crashing: ${taskToCrash.name} (Cost/Unit: ${taskToCrash.crashCostPerUnit})',
      );

      // 3. Crash by 1 unit (or less if close to target)
      double crashAmount = 1.0;
      if (taskToCrash.duration - crashAmount < taskToCrash.crashTime!) {
        crashAmount = taskToCrash.duration - taskToCrash.crashTime!;
      }
      if (projectDuration - crashAmount < targetDuration) {
        crashAmount = projectDuration - targetDuration;
      }

      // Apply crash
      taskToCrash.duration -= crashAmount;
      _log('Crashed ${taskToCrash.name} by $crashAmount units.');

      // Recalculate CPM to see effects and update critical path
      calculateCPM();

      crashSteps.add({
        'taskId': taskToCrash.id,
        'taskName': taskToCrash.name,
        'costAdded': taskToCrash.crashCostPerUnit * crashAmount,
        'timeReduced': crashAmount,
        'newProjectDuration': projectDuration,
      });
    }
    _log('--- Crashing Complete ---');
    return crashSteps;
  }

  /// Generates a Mermaid Graph definition string for the project.
  String generateMermaidDiagram() {
    StringBuffer buffer = StringBuffer();
    buffer.writeln('graph LR');

    // Define nodes
    for (var task in tasks) {
      // Style critical nodes differently
      String style = task.isCritical ? ':::critical' : '';
      // Node label: Name\nDur: X
      buffer.writeln(
        '    ${task.id}["${task.name}<br/>Dur: ${task.duration}"]$style',
      );
    }

    // Define edges
    for (var task in tasks) {
      for (var depId in task.dependencies) {
        buffer.writeln('    $depId --> ${task.id}');
      }
    }

    // Define class styles
    buffer.writeln(
      '    classDef critical fill:#f96,stroke:#333,stroke-width:2px;',
    );

    return buffer.toString();
  }
}
