import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:marg/core/project_logic.dart';
import 'package:marg/ui/adaptive_scaffold.dart';
import 'package:marg/ui/results_screen.dart';
import 'package:marg/ui/task_input_screen.dart';

class ProjectDashboard extends StatefulWidget {
  const ProjectDashboard({super.key});

  @override
  State<ProjectDashboard> createState() => _ProjectDashboardState();
}

class _ProjectDashboardState extends State<ProjectDashboard> {
  final List<Task> _tasks = [];

  void _addTask(Task task) {
    setState(() {
      // Update existing or add new
      final index = _tasks.indexWhere((t) => t.id == task.id);
      if (index != -1) {
        _tasks[index] = task;
      } else {
        _tasks.add(task);
      }
    });
  }

  void _deleteTask(String id) {
    setState(() {
      _tasks.removeWhere((t) => t.id == id);
      // Also remove from dependencies of other tasks
      for (var task in _tasks) {
        task.dependencies.remove(id);
      }
    });
  }

  void _openTaskInput([Task? task]) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => TaskInputScreen(
        onSave: _addTask,
        task: task,
        existingTasks: _tasks,
      )),
    );
  }

  void _analyze() {
    if (_tasks.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ResultsScreen(
        analyzer: ProjectAnalyzer(List.from(_tasks)), // Pass copy to avoid direct mutation issues if possible
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdaptiveScaffold(
      title: 'Project Manager',
      actions: [
        IconButton(
          icon: const Icon(Icons.analytics),
          onPressed: _analyze,
          tooltip: 'Analyze Project',
        ),
      ],
      floatingActionButton: Platform.isIOS || Platform.isMacOS ? null : FloatingActionButton(
        onPressed: () => _openTaskInput(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          if (Platform.isIOS || Platform.isMacOS)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(child: const Text('Add Task'), onPressed: () => _openTaskInput()),
                  CupertinoButton(child: const Text('Analyze'), onPressed: _analyze),
                ],
              ),
            ),
          Expanded(
            child: _tasks.isEmpty 
              ? const Center(child: Text('No tasks added. Start by adding a task.'))
              : ListView.builder(
                  itemCount: _tasks.length,
                  itemBuilder: (context, index) {
                    final task = _tasks[index];
                    return Dismissible(
                      key: Key(task.id),
                      onDismissed: (_) => _deleteTask(task.id),
                      background: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 16), child: const Icon(Icons.delete, color: Colors.white)),
                      child: ListTile(
                        title: Text(task.name),
                        subtitle: Text('Duration: ${task.duration.toStringAsFixed(1)} | Deps: ${task.dependencies.length}'),
                        onTap: () => _openTaskInput(task),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }
}
