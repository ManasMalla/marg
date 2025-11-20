import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:marg/core/project_logic.dart';
import 'package:marg/ui/adaptive_scaffold.dart';

class TaskInputScreen extends StatefulWidget {
  final Function(Task) onSave;
  final Task? task;
  final List<Task> existingTasks;

  const TaskInputScreen({
    super.key,
    required this.onSave,
    this.task,
    required this.existingTasks,
  });

  @override
  State<TaskInputScreen> createState() => _TaskInputScreenState();
}

class _TaskInputScreenState extends State<TaskInputScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _optimisticController;
  late TextEditingController _mostLikelyController;
  late TextEditingController _pessimisticController;
  late TextEditingController _crashTimeController;
  late TextEditingController _crashCostController;
  late TextEditingController _normalCostController;
  
  List<String> _selectedDependencies = [];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.task?.name ?? '');
    _optimisticController = TextEditingController(text: widget.task?.optimisticTime?.toString() ?? '');
    _mostLikelyController = TextEditingController(text: widget.task?.mostLikelyTime?.toString() ?? '');
    _pessimisticController = TextEditingController(text: widget.task?.pessimisticTime?.toString() ?? '');
    _crashTimeController = TextEditingController(text: widget.task?.crashTime?.toString() ?? '');
    _crashCostController = TextEditingController(text: widget.task?.crashCost?.toString() ?? '');
    _normalCostController = TextEditingController(text: widget.task?.normalCost?.toString() ?? '');
    _selectedDependencies = List.from(widget.task?.dependencies ?? []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _optimisticController.dispose();
    _mostLikelyController.dispose();
    _pessimisticController.dispose();
    _crashTimeController.dispose();
    _crashCostController.dispose();
    _normalCostController.dispose();
    super.dispose();
  }

  void _save() {
    if (_formKey.currentState!.validate()) {
      final task = Task(
        id: widget.task?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text,
        optimisticTime: double.tryParse(_optimisticController.text),
        mostLikelyTime: double.tryParse(_mostLikelyController.text),
        pessimisticTime: double.tryParse(_pessimisticController.text),
        crashTime: double.tryParse(_crashTimeController.text),
        crashCost: double.tryParse(_crashCostController.text),
        normalCost: double.tryParse(_normalCostController.text),
        dependencies: _selectedDependencies,
      );
      
      // If only one time is provided, treat it as deterministic duration
      if (task.optimisticTime == null && task.mostLikelyTime != null) {
         task.duration = task.mostLikelyTime!;
      }

      widget.onSave(task);
      Navigator.pop(context);
    }
  }

  Widget _buildTextField(TextEditingController controller, String label, {bool isNumber = false}) {
    if (Platform.isIOS || Platform.isMacOS) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: CupertinoTextField(
          controller: controller,
          placeholder: label,
          keyboardType: isNumber ? TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
        ),
      );
    } else {
      return TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        keyboardType: isNumber ? TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
        validator: (value) {
          if (value == null || value.isEmpty) {
             // Optional fields logic could be here, but for now let's say name is required
             if (label == 'Task Name') return 'Required';
          }
          return null;
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdaptiveScaffold(
      title: widget.task == null ? 'New Task' : 'Edit Task',
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              _buildTextField(_nameController, 'Task Name'),
              const SizedBox(height: 16),
              Text('PERT Estimates (Optional)', style: Theme.of(context).textTheme.titleSmall),
              Row(
                children: [
                  Expanded(child: _buildTextField(_optimisticController, 'Optimistic (a)', isNumber: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildTextField(_mostLikelyController, 'Most Likely (m)', isNumber: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildTextField(_pessimisticController, 'Pessimistic (b)', isNumber: true)),
                ],
              ),
              const SizedBox(height: 16),
              Text('Crashing Data (Optional)', style: Theme.of(context).textTheme.titleSmall),
              Row(
                children: [
                  Expanded(child: _buildTextField(_crashTimeController, 'Crash Time', isNumber: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildTextField(_normalCostController, 'Normal Cost', isNumber: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildTextField(_crashCostController, 'Crash Cost', isNumber: true)),
                ],
              ),
              const SizedBox(height: 16),
              Text('Dependencies', style: Theme.of(context).textTheme.titleSmall),
              Wrap(
                spacing: 8.0,
                children: widget.existingTasks.where((t) => t.id != widget.task?.id).map((t) {
                  final isSelected = _selectedDependencies.contains(t.id);
                  return FilterChip(
                    label: Text(t.name),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedDependencies.add(t.id);
                        } else {
                          _selectedDependencies.remove(t.id);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              if (Platform.isIOS || Platform.isMacOS)
                CupertinoButton.filled(onPressed: _save, child: const Text('Save'))
              else
                ElevatedButton(onPressed: _save, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}
