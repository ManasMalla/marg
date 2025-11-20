import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:marg/ui/adaptive_scaffold.dart';
import 'dart:io';

class ConsoleScreen extends StatelessWidget {
  final List<String> logs;
  final String mermaidSyntax;

  const ConsoleScreen({
    super.key,
    required this.logs,
    required this.mermaidSyntax,
  });

  @override
  Widget build(BuildContext context) {
    return AdaptiveScaffold(
      title: 'Computation Console',
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const TabBar(
              tabs: [
                Tab(text: 'Logs'),
                Tab(text: 'Diagram Syntax'),
              ],
              labelColor: Colors.blue,
            ),
            Expanded(
              child: TabBarView(
                children: [_buildLogsView(context), _buildDiagramView(context)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogsView(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: logs.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            logs[index],
            style: const TextStyle(fontFamily: 'Courier', fontSize: 12),
          ),
        );
      },
    );
  }

  Widget _buildDiagramView(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Copy the following syntax to a Mermaid viewer (e.g., mermaid.live) to visualize the CPM network:',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  mermaidSyntax,
                  style: const TextStyle(fontFamily: 'Courier', fontSize: 12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (Platform.isIOS || Platform.isMacOS)
            CupertinoButton.filled(
              child: const Text('Copy to Clipboard'),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: mermaidSyntax));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copied to clipboard')),
                );
              },
            )
          else
            ElevatedButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text('Copy to Clipboard'),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: mermaidSyntax));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copied to clipboard')),
                );
              },
            ),
        ],
      ),
    );
  }
}
