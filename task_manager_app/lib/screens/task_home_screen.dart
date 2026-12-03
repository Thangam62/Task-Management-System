
import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/task_service.dart';

class TaskHomeScreen extends StatefulWidget {
  const TaskHomeScreen({super.key});

  @override
  State<TaskHomeScreen> createState() => _TaskHomeScreenState();
}

class _TaskHomeScreenState extends State<TaskHomeScreen> {
  final TaskService _taskService = TaskService();
  final TextEditingController _searchController = TextEditingController();

  List<Task> _tasks = [];
  String _selectedFilter = 'All';
  String _selectedMenu = 'Dashboard';
  bool _isLoading = true;

  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF5F6FA);
  static const Color sidebarColor = Color(0xFF171C2C);

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // LOAD TASKS FROM API
  Future<void> _loadTasks() async {
    setState(() => _isLoading = true);

    try {
      final tasks = await _taskService.getTasks();

      if (!mounted) return;

      setState(() {
        _tasks = tasks;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load tasks: $e')),
      );
    }
  }

  // SEARCH AND FILTER
  List<Task> get _filteredTasks {
    return _tasks.where((task) {
      final search = _searchController.text.toLowerCase();

      final matchesSearch =
          task.title.toLowerCase().contains(search) ||
          task.description.toLowerCase().contains(search);

      final matchesFilter =
          _selectedFilter == 'All' ||
          (_selectedFilter == 'Pending' && !task.isCompleted) ||
          (_selectedFilter == 'Completed' && task.isCompleted);

      return matchesSearch && matchesFilter;
    }).toList();
  }

  // ADD AND EDIT TASK
  Future<void> _showTaskDialog({Task? task}) async {
    final titleController = TextEditingController(
      text: task?.title ?? '',
    );

    final descriptionController = TextEditingController(
      text: task?.description ?? '',
    );

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            task == null ? 'Create New Task' : 'Edit Task',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleController,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Task Title',
                      hintText: 'Enter task title',
                      prefixIcon: Icon(Icons.title),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter task title';
                      }

                      if (value.trim().length < 3) {
                        return 'Minimum 3 characters required';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descriptionController,
                    maxLines: 3,
                    maxLength: 300,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText: 'Enter task description',
                      prefixIcon: Icon(Icons.description_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                final newTask = Task(
                  id: task?.id,
                  title: titleController.text.trim(),
                  description: descriptionController.text.trim(),
                  isCompleted: task?.isCompleted ?? false,
                );

                try {
                  if (task == null) {
                    await _taskService.createTask(newTask);
                  } else {
                    await _taskService.updateTask(newTask);
                  }

                  if (!mounted || !dialogContext.mounted) return;

                  Navigator.pop(dialogContext);

                  await _loadTasks();

                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        task == null
                            ? 'Task created successfully'
                            : 'Task updated successfully',
                      ),
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Operation failed: $e')),
                  );
                }
              },
              child: Text(
                task == null ? 'Create Task' : 'Update Task',
              ),
            ),
          ],
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
  }

  // DELETE TASK
  Future<void> _deleteTask(Task task) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Task'),
          content: Text('Delete "${task.title}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true || task.id == null) return;

    try {
      await _taskService.deleteTask(task.id!);
      await _loadTasks();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task deleted successfully')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  // UPDATE TASK STATUS
  Future<void> _toggleTask(Task task, bool value) async {
    final updatedTask = Task(
      id: task.id,
      title: task.title,
      description: task.description,
      isCompleted: value,
    );

    try {
      await _taskService.updateTask(updatedTask);
      await _loadTasks();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status update failed: $e')),
      );
    }
  }

  // SIDEBAR MENU ITEM
  Widget _menuItem(
    IconData icon,
    String title, {
    VoidCallback? onTap,
  }) {
    final selected = _selectedMenu == title;

    return InkWell(
      onTap: onTap ?? () {
        setState(() {
          _selectedMenu = title;

          if (title == 'All Tasks') {
            _selectedFilter = 'All';
          } else if (title == 'Pending Tasks') {
            _selectedFilter = 'Pending';
          } else if (title == 'Completed Tasks') {
            _selectedFilter = 'Completed';
          }
        });
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: selected
              ? primaryColor
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: selected ? Colors.white : Colors.white60,
              size: 20,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white70,
                  fontWeight: selected
                      ? FontWeight.bold
                      : FontWeight.normal,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SIDEBAR
  Widget _buildSidebar() {
    return Container(
      width: 245,
      color: sidebarColor,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),

          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: primaryColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.task_alt,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Task Manager',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 45),

          const Text(
            'MAIN MENU',
            style: TextStyle(
              color: Colors.white38,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),

          const SizedBox(height: 14),

          _menuItem(Icons.dashboard_outlined, 'Dashboard'),

          _menuItem(Icons.task_outlined, 'All Tasks'),

          _menuItem(Icons.pending_actions, 'Pending Tasks'),

          _menuItem(Icons.check_circle_outline, 'Completed Tasks'),

          const SizedBox(height: 30),

          const Text(
            'OTHER',
            style: TextStyle(
              color: Colors.white38,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),

          const SizedBox(height: 14),

          _menuItem(Icons.settings_outlined, 'Settings'),

          const Spacer(),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Color(0xFF6366F1),
                  child: Icon(
                    Icons.person,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Administrator',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Task Manager',
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // STATISTICS CARD
  Widget _buildStatCard(
    String title,
    int count,
    IconData icon,
    Color color,
    String subtitle,
  ) {
    return Container(
      width: 210,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 13,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(
              color: Colors.black45,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // FILTER BUTTON
  Widget _buildFilterButton(String filter) {
    final selected = _selectedFilter == filter;

    return ChoiceChip(
      label: Text(filter),
      selected: selected,
      selectedColor: primaryColor,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.black54,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) {
        setState(() {
          _selectedFilter = filter;
        });
      },
    );
  }

  // TASK CARD
  Widget _buildTaskCard(Task task) {
    final completed = task.isCompleted;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Checkbox(
            value: completed,
            activeColor: Colors.green,
            onChanged: (value) {
              if (value != null) {
                _toggleTask(task, value);
              }
            },
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    decoration: completed
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    color: completed ? Colors.grey : Colors.black87,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  task.description.isEmpty
                      ? 'No description'
                      : task.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),

                const SizedBox(height: 9),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: completed
                        ? Colors.green.withValues(alpha: 0.1)
                        : Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    completed ? 'Completed' : 'Pending',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: completed ? Colors.green : Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            tooltip: 'Edit Task',
            onPressed: () => _showTaskDialog(task: task),
            icon: const Icon(
              Icons.edit_outlined,
              color: primaryColor,
            ),
          ),

          IconButton(
            tooltip: 'Delete Task',
            onPressed: () => _deleteTask(task),
            icon: const Icon(
              Icons.delete_outline,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  // TOP NAVIGATION BAR
  Widget _buildTopBar(bool isMobile) {
    return Container(
      height: 75,
      padding: const EdgeInsets.symmetric(horizontal: 25),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFEEEEEE)),
        ),
      ),
      child: Row(
        children: [
          if (isMobile)
            Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),

          const Expanded(
            child: Text(
              'Dashboard',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadTasks,
            icon: const Icon(
              Icons.refresh,
              color: Colors.black54,
            ),
          ),

          const SizedBox(width: 12),

          const CircleAvatar(
            radius: 19,
            backgroundColor: Color(0xFFE0E7FF),
            child: Icon(
              Icons.person,
              color: primaryColor,
            ),
          ),

          if (!isMobile) ...[
            const SizedBox(width: 10),
            const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Administrator',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                Text(
                  'Admin Account',
                  style: TextStyle(
                    color: Colors.black45,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // MAIN DASHBOARD CONTENT
  Widget _buildDashboardContent() {
    final totalTasks = _tasks.length;

    final completedTasks =
        _tasks.where((task) => task.isCompleted).length;

    final pendingTasks = totalTasks - completedTasks;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Welcome Back!',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 7),

        const Text(
          'Here is what is happening with your tasks today.',
          style: TextStyle(
            color: Colors.black54,
            fontSize: 13,
          ),
        ),

        const SizedBox(height: 28),

        const Text(
          'Overview',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 15),

        Wrap(
          spacing: 15,
          runSpacing: 15,
          children: [
            _buildStatCard(
              'Total Tasks',
              totalTasks,
              Icons.task_alt,
              primaryColor,
              'All tasks',
            ),
            _buildStatCard(
              'Pending Tasks',
              pendingTasks,
              Icons.pending_actions,
              Colors.orange,
              'Tasks to complete',
            ),
            _buildStatCard(
              'Completed Tasks',
              completedTasks,
              Icons.check_circle_outline,
              Colors.green,
              'Successfully completed',
            ),
          ],
        ),

        const SizedBox(height: 32),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Tasks',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            ElevatedButton.icon(
              onPressed: () => _showTaskDialog(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Task'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 17),

        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search tasks...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),

        const SizedBox(height: 14),

        Wrap(
          spacing: 8,
          children: [
            _buildFilterButton('All'),
            _buildFilterButton('Pending'),
            _buildFilterButton('Completed'),
          ],
        ),

        const SizedBox(height: 18),

        if (_filteredTasks.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(35),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 48,
                  color: Colors.grey,
                ),
                SizedBox(height: 12),
                Text(
                  'No tasks found',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Add a task or change your search.',
                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
          )
        else
          ..._filteredTasks.map(_buildTaskCard),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 800;

        return Scaffold(
          backgroundColor: backgroundColor,

          drawer: isMobile
              ? Drawer(
                  width: 245,
                  child: _buildSidebar(),
                )
              : null,

          body: Row(
            children: [
              if (!isMobile) _buildSidebar(),

              Expanded(
                child: Column(
                  children: [
                    _buildTopBar(isMobile),

                    Expanded(
                      child: _isLoading
                          ? const Center(
                              child: CircularProgressIndicator(),
                            )
                          : RefreshIndicator(
                              onRefresh: _loadTasks,
                              child: SingleChildScrollView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(25),
                                child: _buildDashboardContent(),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
