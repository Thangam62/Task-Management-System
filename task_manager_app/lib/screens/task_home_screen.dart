import 'package:material_ui/material_ui.dart';

import '../models/task.dart';
import '../services/task_service.dart';

class TaskHomeScreen extends StatefulWidget {
  const TaskHomeScreen({super.key, this.taskService = const TaskService()});

  final TaskService taskService;

  @override
  State<TaskHomeScreen> createState() => _TaskHomeScreenState();
}

class _TaskHomeScreenState extends State<TaskHomeScreen> {
  TaskService get _taskService => widget.taskService;
  final TextEditingController _searchController = TextEditingController();

  List<Task> _tasks = [];
  String _selectedFilter = 'All';
  String _selectedMenu = 'Dashboard';
  bool _isLoading = true;

  static const Color primaryColor = Color(0xFF5B5CE2);
  static const Color backgroundColor = Color(0xFFF6F7FB);
  static const Color sidebarColor = Color(0xFF171A2B);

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

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to load tasks: $e')));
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
    final titleController = TextEditingController(text: task?.title ?? '');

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
              child: Text(task == null ? 'Create Task' : 'Update Task'),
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

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Delete failed: $e')));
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

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Status update failed: $e')));
    }
  }

  // SIDEBAR MENU ITEM
  Widget _menuItem(IconData icon, String title, {VoidCallback? onTap}) {
    final selected = _selectedMenu == title;

    return InkWell(
      onTap:
          onTap ??
          () {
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? primaryColor : Colors.transparent,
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
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: SafeArea(
        child: SingleChildScrollView(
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

              const SizedBox(height: 36),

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

              const SizedBox(height: 28),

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
                      child: Icon(Icons.person, color: Colors.white),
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
        ),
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEAECF2)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF25284A).withValues(alpha: 0.035),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF73778C),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 19),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF202238),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(color: Color(0xFF9296A8), fontSize: 11),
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
      side: BorderSide(
        color: selected ? primaryColor : const Color(0xFFE7E9F0),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.black54,
        fontWeight: FontWeight.w600,
        fontSize: 12,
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
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAECF2)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF25284A).withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            Checkbox(
              value: completed,
              activeColor: const Color(0xFF27875B),
              onChanged: (value) {
                if (value != null) {
                  _toggleTask(task, value);
                }
              },
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      decoration: completed
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      color: completed
                          ? const Color(0xFF9296A8)
                          : const Color(0xFF282A3C),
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
                      height: 1.4,
                      color: Color(0xFF7C8093),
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
                          ? const Color(0xFFECF8F1)
                          : const Color(0xFFFFF5E9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      completed ? 'Completed' : 'Pending',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: completed
                            ? const Color(0xFF27875B)
                            : const Color(0xFFC17A22),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (constraints.maxWidth < 430)
              PopupMenuButton<String>(
                tooltip: 'Task actions',
                onSelected: (action) {
                  if (action == 'edit') {
                    _showTaskDialog(task: task);
                  } else if (action == 'delete') {
                    _deleteTask(task);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit task')),
                  PopupMenuItem(value: 'delete', child: Text('Delete task')),
                ],
                icon: const Icon(Icons.more_horiz, color: Color(0xFF85899B)),
              )
            else ...[
              IconButton(
                tooltip: 'Edit Task',
                onPressed: () => _showTaskDialog(task: task),
                icon: const Icon(Icons.edit_outlined, color: primaryColor),
              ),
              IconButton(
                tooltip: 'Delete Task',
                onPressed: () => _deleteTask(task),
                icon: const Icon(
                  Icons.delete_outline,
                  color: Color(0xFFD05A63),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // TOP NAVIGATION BAR
  Widget _buildTopBar(bool isMobile) {
    return Container(
      height: 72,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFEAECF2))),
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
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF25273A),
              ),
            ),
          ),

          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadTasks,
            icon: const Icon(Icons.refresh, color: Colors.black54),
          ),

          const SizedBox(width: 12),

          const CircleAvatar(
            radius: 19,
            backgroundColor: Color(0xFFF0EFFF),
            child: Icon(Icons.person, color: primaryColor),
          ),

          if (!isMobile) ...[
            const SizedBox(width: 10),
            const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Administrator',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                ),
                Text(
                  'Admin Account',
                  style: TextStyle(color: Colors.black45, fontSize: 10),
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
    final completedTasks = _tasks.where((task) => task.isCompleted).length;
    final pendingTasks = totalTasks - completedTasks;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        final statColumns = constraints.maxWidth < 300
            ? 1
            : constraints.maxWidth < 760
            ? 2
            : 3;
        const statSpacing = 12.0;
        final statWidth =
            (constraints.maxWidth - statSpacing * (statColumns - 1)) /
            statColumns;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(compact ? 20 : 26),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF383A9C), Color(0xFF6869E8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: primaryColor.withValues(alpha: 0.18),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'YOUR TASK SPACE',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Welcome Back!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 23 : 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          'Make today count. Take it one task at a time.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: () => _showTaskDialog(),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Create a task'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF4546B2),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 20),
                    Container(
                      width: 116,
                      height: 116,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: const Icon(
                        Icons.checklist_rounded,
                        color: Colors.white,
                        size: 66,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Your overview',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF25273A),
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'A quick look at your progress',
              style: TextStyle(color: Color(0xFF85899B), fontSize: 12),
            ),
            const SizedBox(height: 15),
            Wrap(
              spacing: statSpacing,
              runSpacing: statSpacing,
              children: [
                SizedBox(
                  width: statWidth,
                  child: _buildStatCard(
                    'Total tasks',
                    totalTasks,
                    Icons.task_alt_rounded,
                    primaryColor,
                    'Across your workspace',
                  ),
                ),
                SizedBox(
                  width: statWidth,
                  child: _buildStatCard(
                    'Pending tasks',
                    pendingTasks,
                    Icons.pending_actions_rounded,
                    const Color(0xFFE7A33E),
                    'Ready for your focus',
                  ),
                ),
                SizedBox(
                  width: statWidth,
                  child: _buildStatCard(
                    'Completed tasks',
                    completedTasks,
                    Icons.check_circle_outline_rounded,
                    const Color(0xFF3BA879),
                    'Great work so far',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your tasks',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF25273A),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Keep your priorities moving',
                        style: TextStyle(
                          color: Color(0xFF85899B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!compact)
                  Text(
                    '$totalTasks ${totalTasks == 1 ? 'task' : 'tasks'}',
                    style: const TextStyle(
                      color: Color(0xFF85899B),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search your tasks',
                hintStyle: const TextStyle(color: Color(0xFF9A9EAE)),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF85899B)),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFEAECF2)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: primaryColor),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 7,
              children: [
                _buildFilterButton('All'),
                _buildFilterButton('Pending'),
                _buildFilterButton('Completed'),
              ],
            ),
            const SizedBox(height: 10),
            if (_filteredTasks.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 36,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFEAECF2)),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF0EFFF),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.task_alt_rounded,
                        size: 30,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Nothing on your list yet',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF292B3E),
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Create a task to get your day moving.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF85899B), fontSize: 12),
                    ),
                    const SizedBox(height: 14),
                    TextButton.icon(
                      onPressed: () => _showTaskDialog(),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Create your first task'),
                    ),
                  ],
                ),
              )
            else
              ..._filteredTasks.map(_buildTaskCard),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 800;

        return Scaffold(
          backgroundColor: backgroundColor,

          drawer: isMobile ? Drawer(width: 245, child: _buildSidebar()) : null,

          body: Row(
            children: [
              if (!isMobile) _buildSidebar(),

              Expanded(
                child: Column(
                  children: [
                    _buildTopBar(isMobile),

                    Expanded(
                      child: _isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : RefreshIndicator(
                              onRefresh: _loadTasks,
                              child: SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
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
