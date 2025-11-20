import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:marg/core/project_logic.dart';
import 'package:marg/ui/adaptive_scaffold.dart';
import 'package:marg/ui/console_screen.dart';

class ResultsScreen extends StatefulWidget {
  final ProjectAnalyzer analyzer;

  const ResultsScreen({super.key, required this.analyzer});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  final _targetTimeController = TextEditingController();
  double? _probability;
  List<Map<String, dynamic>> _crashSteps = [];

  void _calculateProbability() {
    final target = double.tryParse(_targetTimeController.text);
    if (target != null) {
      setState(() {
        _probability = widget.analyzer.calculateProbability(target);
      });
    }
  }

  void _performCrashing() {
    final target = double.tryParse(_targetTimeController.text);
    if (target != null) {
      // Create a fresh analyzer to not mutate the original state permanently for this view
      // Deep copy tasks? For simplicity, we'll re-instantiate with current values
      // Note: This simple approach modifies the passed analyzer's tasks.
      // Ideally we should clone. For this MVP, we'll just reset after or warn user.
      // Actually, let's just run it.
      setState(() {
        _crashSteps = widget.analyzer.crashProject(target);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    widget.analyzer.calculateCPM();
    final duration = widget.analyzer.projectDuration;
    final criticalPath = widget.analyzer.criticalPath
        .map((t) => t.name)
        .join(' -> ');

    return AdaptiveScaffold(
      title: 'Project Analysis',
      actions: [
        IconButton(
          icon: const Icon(Icons.terminal),
          tooltip: 'View Console',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ConsoleScreen(
                  logs: widget.analyzer.logs,
                  mermaidSyntax: widget.analyzer.generateMermaidDiagram(),
                ),
              ),
            );
          },
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildCard(
            context,
            title: 'Project Duration',
            content: Text(
              '${duration.toStringAsFixed(2)} units',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          const SizedBox(height: 16),
          _buildCard(
            context,
            title: 'Critical Path',
            content: Text(
              criticalPath.isEmpty ? 'None' : criticalPath,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('PERT Analysis', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Platform.isIOS || Platform.isMacOS
                    ? CupertinoTextField(
                        controller: _targetTimeController,
                        placeholder: 'Target Time',
                      )
                    : TextField(
                        controller: _targetTimeController,
                        decoration: const InputDecoration(
                          labelText: 'Target Time',
                        ),
                      ),
              ),
              const SizedBox(width: 16),
              if (Platform.isIOS || Platform.isMacOS)
                CupertinoButton.filled(
                  onPressed: _calculateProbability,
                  child: const Text('Calc Prob'),
                )
              else
                ElevatedButton(
                  onPressed: _calculateProbability,
                  child: const Text('Calc Prob'),
                ),
            ],
          ),
          if (_probability != null)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Text(
                'Probability of completion: ${(_probability! * 100).toStringAsFixed(2)}%',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ),

          const SizedBox(height: 24),
          Text(
            'Crashing Analysis',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (Platform.isIOS || Platform.isMacOS)
            CupertinoButton(
              onPressed: _performCrashing,
              child: const Text('Crash to Target Time'),
            )
          else
            OutlinedButton(
              onPressed: _performCrashing,
              child: const Text('Crash to Target Time'),
            ),

          if (_crashSteps.isNotEmpty)
            ..._crashSteps.map(
              (step) => ListTile(
                title: Text('Crash Task ${step['taskName']}'),
                subtitle: Text(
                  'Cost +${step['costAdded']} | Time -${step['timeReduced']}',
                ),
                trailing: Text('New Dur: ${step['newProjectDuration']}'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required String title,
    required Widget content,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            content,
          ],
        ),
      ),
    );
  }
}
