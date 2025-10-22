import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const TaskApp());
}

class Task {
  String name;
  bool done;
  int priority; // 0 = low, 1 = medium, 2 = high

  Task({required this.name, this.done = false, this.priority = 1});

  Map<String, dynamic> toMap() => {
        'name': name,
        'done': done,
        'priority': priority,
      };

  factory Task.fromMap(Map<String, dynamic> m) => Task(
        name: m['name'] as String,
        done: m['done'] as bool,
        priority: (m['priority'] as num).toInt(),
      );
}

class TaskApp extends StatefulWidget {
  const TaskApp({Key? key}) : super(key: key);

  @override
  State<TaskApp> createState() => _TaskAppState();
}

class _TaskAppState extends State<TaskApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void toggleTheme(bool isDark) {
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CW-03 Tasks',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch: Colors.indigo,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.indigo,
      ),
      home: TaskListScreen(
        onToggleTheme: toggleTheme,
        themeMode: _themeMode,
      ),
    );
  }
}

class TaskListScreen extends StatefulWidget {
  final void Function(bool) onToggleTheme;
  final ThemeMode themeMode;

  const TaskListScreen({
    Key? key,
    required this.onToggleTheme,
    required this.themeMode,
  }) : super(key: key);

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TextEditingController _controller = TextEditingController();
  int _selectedPriority = 1; // default medium
  List<Task> _tasks = [];
  bool _sortByPriorityDescending = false;

  static const String storageKey = 'cw03_tasks_v1';

  @override
  void initState() {
    super.initState();
    _loadTasksFromPrefs();
  }

  Future<void> _loadTasksFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(storageKey);
    if (jsonString != null) {
      final List decoded = jsonDecode(jsonString) as List;
      setState(() {
        _tasks = decoded.map((e) => Task.fromMap(e as Map<String, dynamic>)).toList();
      });
    }
  }

  Future<void> _saveTasksToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_tasks.map((t) => t.toMap()).toList());
    await prefs.setString(storageKey, encoded);
  }

  void _addTask() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _tasks.add(Task(name: text, done: false, priority: _selectedPriority));
      _controller.clear();
      _selectedPriority = 1;
      _applySort(); // reflect sorting on add
    });

    _saveTasksToPrefs();
  }

  void _toggleTaskDone(int index, bool? value) {
    setState(() {
      _tasks[index].done = value ?? false;
    });
    _saveTasksToPrefs();
  }

  void _deleteTask(int index) {
    setState(() {
      _tasks.removeAt(index);
    });
    _saveTasksToPrefs();
  }

  void _applySort() {
    setState(() {
      _tasks.sort((a, b) {
        final cmp = b.priority.compareTo(a.priority);
        return _sortByPriorityDescending ? cmp : -cmp;
      });
    });
  }

  void _toggleSortOrder() {
    setState(() {
      _sortByPriorityDescending = !_sortByPriorityDescending;
      _applySort();
    });
  }

  String _priorityLabel(int p) {
    switch (p) {
      case 2:
        return 'High';
      case 1:
        return 'Medium';
      default:
        return 'Low';
    }
  }

  Color? _priorityColor(BuildContext context, int p) {
    switch (p) {
      case 2:
        return Colors.redAccent;
      case 1:
        return Colors.orangeAccent;
      default:
        return Colors.greenAccent.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.themeMode == ThemeMode.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('CW-03 Task Manager'),
        actions: [
          IconButton(
            tooltip: 'Sort by priority',
            icon: Row(
              children: [
                const Icon(Icons.sort),
                const SizedBox(width: 4),
                Text(_sortByPriorityDescending ? 'High→Low' : 'Low→High'),
              ],
            ),
            onPressed: _toggleSortOrder,
          ),
          // Theme toggle
          IconButton(
            tooltip: 'Toggle theme',
            icon: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
            onPressed: () => widget.onToggleTheme(!isDark),
          ),
        ],
      ),
      body: Column(
        children: [
          // Input row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    onSubmitted: (_) => _addTask(),
                    decoration: const InputDecoration(
                      labelText: 'Task name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Priority selector
                DropdownButton<int>(
                  value: _selectedPriority,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Low')),
                    DropdownMenuItem(value: 1, child: Text('Medium')),
                    DropdownMenuItem(value: 2, child: Text('High')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _selectedPriority = v);
                  },
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addTask,
                  child: const Text('Add'),
                ),
              ],
            ),
          ),

          // Count header + optional clear
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Text('Tasks: ${_tasks.length}'),
                const Spacer(),
                if (_tasks.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _tasks.clear();
                      });
                      _saveTasksToPrefs();
                    },
                    child: const Text('Clear all'),
                  ),
              ],
            ),
          ),

          const Divider(height: 1),
          // Task list
          Expanded(
            child: _tasks.isEmpty
                ? const Center(child: Text('No tasks yet — add one!'))
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: _tasks.length,
                    itemBuilder: (context, i) {
                      final task = _tasks[i];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        child: ListTile(
                          leading: Checkbox(
                            value: task.done,
                            onChanged: (v) => _toggleTaskDone(i, v),
                          ),
                          title: Text(
                            task.name,
                            style: TextStyle(
                              decoration: task.done ? TextDecoration.lineThrough : null,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _priorityColor(context, task.priority)?.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _priorityLabel(task.priority),
                                  style: TextStyle(
                                    color: _priorityColor(context, task.priority),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(task.done ? 'Completed' : 'Incomplete'),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _confirmDelete(i),
                          ),
                          onTap: () {
                            // quick toggle done on tile tap
                            _toggleTaskDone(i, !task.done);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(int index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('Delete "${_tasks[index].name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              _deleteTask(index);
              Navigator.of(ctx).pop();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
