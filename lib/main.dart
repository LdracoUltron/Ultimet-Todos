import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize Firebase with auto-generated configuration
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const UltimetTodosApp());
}

class UltimetTodosApp extends StatelessWidget {
  const UltimetTodosApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseText = GoogleFonts.orbitronTextTheme(ThemeData.dark().textTheme);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Ultimet Todos',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF070D2C),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF29D9FF),
          brightness: Brightness.dark,
        ),
        textTheme: baseText.copyWith(
          bodyMedium: GoogleFonts.teko(
            color: const Color(0xFFA8C6FF),
            fontSize: 18,
            letterSpacing: 0.6,
          ),
        ),
      ),
      home: const AuthGateway(),
    );
  }
}

class AuthGateway extends StatefulWidget {
  const AuthGateway({super.key});

  @override
  State<AuthGateway> createState() => _AuthGatewayState();
}

enum _UsernameStatus { idle, checking, available, taken }

class _AuthGatewayState extends State<AuthGateway> {
  final TextEditingController _usernameController = TextEditingController();
  bool _isLoading = false;
  String? _activeUsername;
  String? _error;
  String _normalizedPreview = '';
  _UsernameStatus _status = _UsernameStatus.idle;
  Timer? _debounce;

  String _normalizeUsername(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^a-z0-9_\.]'), '');
  }

  void _onUsernameChanged(String raw) {
    final normalized = _normalizeUsername(raw);
    setState(() {
      _normalizedPreview = normalized;
      _error = null;
      _status = normalized.length < 3
          ? _UsernameStatus.idle
          : _UsernameStatus.checking;
    });
    _debounce?.cancel();
    if (normalized.length < 3) return;
    _debounce = Timer(const Duration(milliseconds: 600), () {
      _checkUsernameAvailability(normalized);
    });
  }

  Future<void> _checkUsernameAvailability(String username) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('ultimet_usernames')
          .doc(username)
          .get();
      if (!mounted) return;
      setState(() {
        _status =
            doc.exists ? _UsernameStatus.taken : _UsernameStatus.available;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _status = _UsernameStatus.idle);
    }
  }

  Future<void> _registerOrLogin() async {
    final username = _normalizeUsername(_usernameController.text);
    if (username.length < 3) {
      setState(() {
        _error = 'Username must be at least 3 characters.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final usernameRef = FirebaseFirestore.instance
          .collection('ultimet_usernames')
          .doc(username);
      final doc = await usernameRef.get();
      if (!doc.exists) {
        await usernameRef.set({
          'username': username,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      if (!mounted) return;
      setState(() {
        _activeUsername = username;
      });
    } on FirebaseException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Firebase error: ${e.message ?? e.code}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error: $e';
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_activeUsername != null) {
      return HomeShell(cloudUserKey: _activeUsername!);
    }

    return Scaffold(
      body: NeonBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: NeonPanel(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'USERNAME LOGIN',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.orbitron(
                            color: const Color(0xFF4AF6FF),
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'New username হলে auto-register হবে. Existing username হলে login হবে.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF9FC1EA), fontSize: 13),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _usernameController,
                          enabled: !_isLoading,
                          textInputAction: TextInputAction.done,
                          onChanged: _onUsernameChanged,
                          onSubmitted: (_) => _registerOrLogin(),
                          style: const TextStyle(color: Color(0xFFE5F1FF)),
                          decoration: InputDecoration(
                            labelText: 'Unique Username',
                            labelStyle: const TextStyle(color: Color(0xFF8FB0DC)),
                            hintText: 'example_user',
                            hintStyle: const TextStyle(color: Color(0xFF57749D)),
                            filled: true,
                            fillColor: const Color(0x55131C47),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0x4434E7FF)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0x4434E7FF)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFF36EEFF), width: 1.2),
                            ),
                            suffixIcon: _status == _UsernameStatus.checking
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.8,
                                        color: Color(0xFF57ADFF),
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        if (_normalizedPreview.isNotEmpty) ...[  
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '@$_normalizedPreview',
                                style: const TextStyle(
                                  color: Color(0xFF6BACD8),
                                  fontSize: 11,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              if (_status == _UsernameStatus.available)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0x2247F57F),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'Available — will register',
                                    style: TextStyle(
                                        color: Color(0xFF47F57F), fontSize: 10),
                                  ),
                                )
                              else if (_status == _UsernameStatus.taken)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0x2242E7FF),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'Exists — will login',
                                    style: TextStyle(
                                        color: Color(0xFF42E7FF), fontSize: 10),
                                  ),
                                ),
                            ],
                          ),
                        ],
                        if (_error != null) ...[  
                          const SizedBox(height: 10),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFFFF8CA0), fontSize: 12),
                          ),
                        ],
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _registerOrLogin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2CEBFF),
                              foregroundColor: const Color(0xFF04142D),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(
                                    'REGISTER / LOGIN',
                                    style: GoogleFonts.orbitron(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum TaskCategory { personal, work, health, shopping, study, other }

enum TaskPriority { low, med, high, urgent }

class TaskItem {
  TaskItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.startTime,
    required this.duration,
    required this.date,
    this.done = false,
  });

  final String id;
  String title;
  String description;
  TaskCategory category;
  TaskPriority priority;
  DateTime date;
  TimeOfDay startTime;
  Duration duration;
  bool done;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category.name,
      'priority': priority.name,
      'date': date.toIso8601String(),
      'startHour': startTime.hour,
      'startMinute': startTime.minute,
      'durationMinutes': duration.inMinutes,
      'done': done,
    };
  }

  factory TaskItem.fromJson(Map<String, dynamic> json) {
    return TaskItem(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: TaskCategory.values.firstWhere(
        (v) => v.name == json['category'],
        orElse: () => TaskCategory.other,
      ),
      priority: TaskPriority.values.firstWhere(
        (v) => v.name == json['priority'],
        orElse: () => TaskPriority.med,
      ),
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      startTime: TimeOfDay(
        hour: json['startHour'] as int? ?? 9,
        minute: json['startMinute'] as int? ?? 0,
      ),
      duration: Duration(minutes: json['durationMinutes'] as int? ?? 30),
      done: json['done'] as bool? ?? false,
    );
  }
}

class HabitItem {
  HabitItem({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    Set<int>? doneDays,
    List<String>? goals,
  })  : doneDays = doneDays ?? <int>{},
        goals = goals ?? <String>[];

  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final Set<int> doneDays;
  final List<String> goals;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'iconCodePoint': icon.codePoint,
      'iconFontFamily': icon.fontFamily,
      'iconFontPackage': icon.fontPackage,
      'color': color.toARGB32(),
      'doneDays': doneDays.toList(),
      'goals': goals,
    };
  }

  factory HabitItem.fromJson(Map<String, dynamic> json) {
    return HabitItem(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Habit',
      icon: IconData(
        json['iconCodePoint'] as int? ?? Icons.star_rounded.codePoint,
        fontFamily: json['iconFontFamily'] as String?,
        fontPackage: json['iconFontPackage'] as String?,
      ),
      color: Color(json['color'] as int? ?? const Color(0xFF30E9FF).toARGB32()),
      doneDays: (json['doneDays'] as List<dynamic>? ?? <dynamic>[])
          .map((e) => e as int)
          .toSet(),
      goals: (json['goals'] as List<dynamic>? ?? <dynamic>[])
          .map((e) => e as String)
          .toList(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.cloudUserKey});

  final String cloudUserKey;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _cloudCollection = 'ultimet_app_states';

  int _tab = 0;
  TaskCategory? _taskFilter;
  bool _isLoaded = false;
  String _userName = 'AGENT';
  String _userHandle = '@agent_001';
  String _userAvatar = '⚡';
  DateTime _calendarViewMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _calendarSelectedDate = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  TaskCategory? _taskCategoryFromName(String? name) {
    if (name == null || name.isEmpty) return null;
    return TaskCategory.values.where((value) => value.name == name).firstOrNull;
  }

  DocumentReference<Map<String, dynamic>>? _stateDocRef() {
    final key = widget.cloudUserKey.trim().toLowerCase();
    if (key.isEmpty) return null;
    return FirebaseFirestore.instance.collection(_cloudCollection).doc(key);
  }

  Future<Map<String, dynamic>?> _fetchCloudState() async {
    final ref = _stateDocRef();
    if (ref == null) return null;
    try {
      final doc = await ref.get();
      return doc.data();
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _buildCloudStatePayload() {
    final currentMonthStamp = '${DateTime.now().year}-${DateTime.now().month}';
    return {
      'userName': _userName,
      'userHandle': _userHandle,
      'userAvatar': _userAvatar,
      'tab': _tab,
      'taskFilter': _taskFilter?.name ?? '',
      'calendarViewMonth': _calendarViewMonth.toIso8601String(),
      'calendarSelectedDate': _calendarSelectedDate.toIso8601String(),
      'habitsMonthStamp': currentMonthStamp,
      'tasks': _tasks.map((task) => task.toJson()).toList(),
      'habits': _habits.map((habit) => habit.toJson()).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Future<void> _syncCloudState() async {
    final ref = _stateDocRef();
    if (ref == null) return;
    try {
      await ref.set(
            _buildCloudStatePayload(),
            SetOptions(merge: true),
          );
    } catch (_) {
      // Keep UI usable when network is unavailable.
    }
  }

  final List<TaskItem> _tasks = <TaskItem>[
    TaskItem(
      id: 't1',
      title: 'Go to school',
      description: 'Math class and project prep',
      category: TaskCategory.study,
      priority: TaskPriority.high,
      date: DateTime.now(),
      startTime: const TimeOfDay(hour: 8, minute: 50),
      duration: const Duration(minutes: 35),
    ),
  ];

  final List<HabitItem> _habits = <HabitItem>[
    HabitItem(
      id: 'h1',
      name: 'Workout',
      icon: Icons.flash_on_rounded,
      color: const Color(0xFFFF00A8),
      doneDays: <int>{2, 3, 5, 12},
      goals: <String>['4 sessions this month'],
    ),
  ];

  List<TaskItem> get _filteredTasks {
    if (_taskFilter == null) return _tasks;
    return _tasks.where((task) => task.category == _taskFilter).toList();
  }

  int get _doneCount => _tasks.where((task) => task.done).length;
  int get _pendingCount => _tasks.where((task) => !task.done).length;
  double get _completionRate => _tasks.isEmpty ? 0 : _doneCount / _tasks.length;

  @override
  void initState() {
    super.initState();
    _userHandle = '@${widget.cloudUserKey}';
    _loadState();
  }

  Future<void> _loadState() async {
    final currentMonthStamp = '${DateTime.now().year}-${DateTime.now().month}';
    var savedMonthStamp = currentMonthStamp;

    final loadedTasks = <TaskItem>[];
    final loadedHabits = <HabitItem>[];
    var hasCloudTasks = false;
    var hasCloudHabits = false;

    String? savedName;
    String? savedHandle;
    String? savedAvatar;
    int? savedTab;
    String? savedTaskFilter;
    String? savedCalendarViewMonth;
    String? savedCalendarSelectedDate;

    final cloudState = await _fetchCloudState();
    if (cloudState != null) {
      savedName = cloudState['userName'] as String?;
      savedHandle = cloudState['userHandle'] as String?;
      savedAvatar = cloudState['userAvatar'] as String?;
      savedTab = cloudState['tab'] as int?;
      savedTaskFilter = cloudState['taskFilter'] as String?;
      savedCalendarViewMonth = cloudState['calendarViewMonth'] as String?;
      savedCalendarSelectedDate = cloudState['calendarSelectedDate'] as String?;
      savedMonthStamp = cloudState['habitsMonthStamp'] as String? ?? currentMonthStamp;

      final cloudTasks = cloudState['tasks'];
      if (cloudTasks is List) {
        hasCloudTasks = true;
        loadedTasks
          ..addAll(
            cloudTasks
                .map((e) => TaskItem.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList(),
          );
      }

      final cloudHabits = cloudState['habits'];
      if (cloudHabits is List) {
        hasCloudHabits = true;
        loadedHabits
          ..addAll(
            cloudHabits
                .map((e) => HabitItem.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList(),
          );
      }
    }

    final monthChanged = savedMonthStamp != currentMonthStamp;

    if (!mounted) return;

    setState(() {
      if (savedTab != null) _tab = savedTab.clamp(0, 3);
      _taskFilter = savedTaskFilter == null || savedTaskFilter.isEmpty
          ? null
          : _taskCategoryFromName(savedTaskFilter);
      if (savedName != null && savedName.isNotEmpty) _userName = savedName;
      if (savedHandle != null && savedHandle.isNotEmpty) _userHandle = savedHandle;
      if (savedAvatar != null && savedAvatar.isNotEmpty) _userAvatar = savedAvatar;
      if (savedCalendarViewMonth != null) {
        _calendarViewMonth = DateTime.tryParse(savedCalendarViewMonth) ?? _calendarViewMonth;
      }
      if (savedCalendarSelectedDate != null) {
        _calendarSelectedDate = DateTime.tryParse(savedCalendarSelectedDate) ?? _calendarSelectedDate;
      }
      if (hasCloudTasks) {
        _tasks
          ..clear()
          ..addAll(loadedTasks);
      }

      if (hasCloudHabits) {
        _habits
          ..clear()
          ..addAll(loadedHabits);
      }

      if (monthChanged) {
        for (final habit in _habits) {
          habit.doneDays.clear();
        }
      }
      _isLoaded = true;
    });

    if (cloudState == null || monthChanged) {
      await _saveState();
    }
  }

  Future<void> _saveState() async {
    await _syncCloudState();
  }

  Future<void> _setTab(int value) async {
    setState(() => _tab = value);
    await _saveState();
  }

  Future<void> _setTaskFilter(TaskCategory? value) async {
    setState(() => _taskFilter = value);
    await _saveState();
  }

  Future<void> _updateCalendarState(DateTime viewMonth, DateTime selectedDate) async {
    _calendarViewMonth = DateTime(viewMonth.year, viewMonth.month, 1);
    _calendarSelectedDate = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    await _saveState();
  }

  Future<void> _updateUserName(String name) async {
    setState(() => _userName = name);
    await _saveState();
  }

  Future<void> _updateUserHandle(String handle) async {
    final normalized = _normalizeUserHandle(handle);
    setState(() => _userHandle = normalized);
    await _saveState();
  }

  String _normalizeUserHandle(String value) {
    final cleaned = value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^a-z0-9_\.]'), '');
    if (cleaned.isEmpty) return '@agent_001';
    return cleaned.startsWith('@') ? cleaned : '@$cleaned';
  }

  Future<void> _updateUserAvatar(String avatar) async {
    setState(() => _userAvatar = avatar);
    await _saveState();
  }

  Future<void> _createTask() async {
    final task = await Navigator.of(context).push<TaskItem>(
      MaterialPageRoute(builder: (_) => const CreateTaskScreen()),
    );
    if (task != null) {
      setState(() {
        _tasks.insert(0, task);
      });
      await _saveState();
    }
  }

  Future<void> _createHabit() async {
    final habit = await showDialog<HabitItem>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const CreateHabitDialog(),
    );
    if (habit != null) {
      setState(() {
        _habits.add(habit);
      });
      await _saveState();
    }
  }

  Future<void> _toggleTaskDone(TaskItem task) async {
    setState(() => task.done = !task.done);
    await _saveState();
  }

  Future<void> _deleteTask(TaskItem task) async {
    setState(() => _tasks.remove(task));
    await _saveState();
  }

  Future<void> _editTask(TaskItem task) async {
    final edited = await showDialog<TaskItem>(
      context: context,
      builder: (_) => EditTaskDialog(task: task),
    );
    if (edited == null) return;
    setState(() {
      task.title = edited.title;
      task.description = edited.description;
      task.category = edited.category;
      task.priority = edited.priority;
      task.date = edited.date;
      task.startTime = edited.startTime;
      task.duration = edited.duration;
    });
    await _saveState();
  }

  Future<void> _changeTaskStartTime(TaskItem task) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: task.startTime,
    );
    if (picked == null) return;
    setState(() => task.startTime = picked);
    await _saveState();
  }

  Future<void> _changeTaskPriority(TaskItem task) async {
    final picked = await showDialog<TaskPriority>(
      context: context,
      builder: (_) => ChangePriorityDialog(initialPriority: task.priority),
    );
    if (picked == null) return;
    setState(() => task.priority = picked);
    await _saveState();
  }

  Future<void> _toggleHabitDay(HabitItem habit, int day) async {
    setState(() {
      if (habit.doneDays.contains(day)) {
        habit.doneDays.remove(day);
      } else {
        habit.doneDays.add(day);
      }
    });
    await _saveState();
  }

  void _reorderTasks(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex--;

      if (_taskFilter == null) {
        final moving = _tasks.removeAt(oldIndex);
        _tasks.insert(newIndex, moving);
        return;
      }

      // Reorder only visible (filtered) tasks, then merge back while preserving
      // non-filtered tasks in their original positions.
      final visible = _filteredTasks.toList();
      final moving = visible.removeAt(oldIndex);
      visible.insert(newIndex, moving);

      var visibleCursor = 0;
      for (int i = 0; i < _tasks.length; i++) {
        if (_tasks[i].category == _taskFilter) {
          _tasks[i] = visible[visibleCursor++];
        }
      }
    });
    _saveState();
  }

  Future<void> _addHabitGoal(HabitItem habit, String goal) async {
    setState(() {
      habit.goals.add(goal);
    });
    await _saveState();
  }

  Future<void> _editHabitGoal(
      HabitItem habit, String oldGoal, String newGoal) async {
    setState(() {
      final idx = habit.goals.indexOf(oldGoal);
      if (idx != -1) habit.goals[idx] = newGoal;
    });
    await _saveState();
  }

  Future<void> _editHabit(HabitItem habit) async {
    final edited = await showDialog<HabitItem>(
      context: context,
      builder: (_) => EditHabitDialog(habit: habit),
    );
    if (edited == null) return;

    setState(() {
      final i = _habits.indexWhere((h) => h.id == habit.id);
      if (i == -1) return;
      _habits[i] = HabitItem(
        id: habit.id,
        name: edited.name,
        icon: edited.icon,
        color: edited.color,
        doneDays: habit.doneDays,
        goals: habit.goals,
      );
    });
    await _saveState();
  }

  Future<void> _deleteHabit(HabitItem habit) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF272752),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'DELETE HABIT?',
          style: GoogleFonts.orbitron(color: const Color(0xFFFF7A8C), fontSize: 16),
        ),
        content: Text(
          '"${habit.name}" will be removed permanently.',
          style: const TextStyle(color: Color(0xFFB9C9E8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Color(0xFFFF8A9A))),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    setState(() => _habits.removeWhere((h) => h.id == habit.id));
    await _saveState();
  }

  Future<void> _removeHabitGoal(HabitItem habit, String goal) async {
    setState(() {
      habit.goals.remove(goal);
    });
    await _saveState();
  }

  Widget _buildBody() {
    switch (_tab) {
      case 0:
        return TasksScreen(
          key: const ValueKey('tab_tasks'),
          tasks: _filteredTasks,
          totalTasks: _tasks.length,
          doneCount: _doneCount,
          pendingCount: _pendingCount,
          completionRate: _completionRate,
          selectedCategory: _taskFilter,
          onCategoryChanged: _setTaskFilter,
          onToggleDone: _toggleTaskDone,
          onDelete: _deleteTask,
          onEdit: _editTask,
          onChangeStartTime: _changeTaskStartTime,
          onChangePriority: _changeTaskPriority,
          onAddPressed: _createTask,
          onReorder: _reorderTasks,
        );
      case 1:
        return CalendarScreen(
          key: const ValueKey('tab_calendar'),
          tasks: _tasks,
          doneCount: _doneCount,
          pendingCount: _pendingCount,
          initialViewMonth: _calendarViewMonth,
          initialSelectedDate: _calendarSelectedDate,
          onStateChanged: _updateCalendarState,
        );
      case 2:
        return HabitsScreen(
          key: const ValueKey('tab_habits'),
          habits: _habits,
          onAddHabit: _createHabit,
          onToggleDay: _toggleHabitDay,
          onAddGoal: _addHabitGoal,
          onRemoveGoal: _removeHabitGoal,
          onEditGoal: _editHabitGoal,
          onEditHabit: _editHabit,
          onDeleteHabit: _deleteHabit,
        );
      default:
        return ProfileScreen(
          key: const ValueKey('tab_profile'),
          totalTasks: _tasks.length,
          doneCount: _doneCount,
          pendingCount: _pendingCount,
          completionRate: _completionRate,
          habits: _habits,
          tasks: _tasks,
          userName: _userName,
          userHandle: _userHandle,
          userAvatar: _userAvatar,
          onUpdateName: _updateUserName,
          onUpdateHandle: _updateUserHandle,
          onUpdateAvatar: _updateUserAvatar,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded) {
      return const Scaffold(
        body: NeonBackground(
          child: Center(
            child: CircularProgressIndicator(color: Color(0xFF2CEBFF)),
          ),
        ),
      );
    }

    return Scaffold(
      body: NeonBackground(
        child: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final slide = Tween<Offset>(
                begin: const Offset(0.045, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: _buildBody(),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        height: 76,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        decoration: BoxDecoration(
          color: const Color(0x8812163F),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0x4437E5FF)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _NavItem(
              icon: Icons.task_alt_rounded,
              label: 'Tasks',
              active: _tab == 0,
              onTap: () => _setTab(0),
            ),
            _NavItem(
              icon: Icons.calendar_month_rounded,
              label: 'Calendar',
              active: _tab == 1,
              onTap: () => _setTab(1),
            ),
            _NavItem(
              icon: Icons.auto_awesome,
              label: 'Habits',
              active: _tab == 2,
              onTap: () => _setTab(2),
            ),
            _NavItem(
              icon: Icons.person_rounded,
              label: 'Profile',
              active: _tab == 3,
              onTap: () => _setTab(3),
            ),
          ],
        ),
      ),
    );
  }
}

class TasksScreen extends StatelessWidget {
  const TasksScreen({
    super.key,
    required this.tasks,
    required this.totalTasks,
    required this.doneCount,
    required this.pendingCount,
    required this.completionRate,
    required this.selectedCategory,
    required this.onCategoryChanged,
    required this.onToggleDone,
    required this.onDelete,
    required this.onEdit,
    required this.onChangeStartTime,
    required this.onChangePriority,
    required this.onAddPressed,
    required this.onReorder,
  });

  final List<TaskItem> tasks;
  final int totalTasks;
  final int doneCount;
  final int pendingCount;
  final double completionRate;
  final TaskCategory? selectedCategory;
  final ValueChanged<TaskCategory?> onCategoryChanged;
  final Future<void> Function(TaskItem task) onToggleDone;
  final Future<void> Function(TaskItem task) onDelete;
  final Future<void> Function(TaskItem task) onEdit;
  final Future<void> Function(TaskItem task) onChangeStartTime;
  final Future<void> Function(TaskItem task) onChangePriority;
  final VoidCallback onAddPressed;
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting =
        hour < 12 ? 'Good Morning' : (hour < 17 ? 'Good Afternoon' : 'Good Evening');

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      child: Stack(
        children: [
          ReorderableListView.builder(
            padding: const EdgeInsets.only(bottom: 110),
            buildDefaultDragHandles: false,
            onReorder: tasks.isEmpty ? (oldIndex, newIndex) {} : onReorder,
            proxyDecorator: (child, index, animation) => Material(
              color: Colors.transparent,
              elevation: 0,
              child: ScaleTransition(
                scale: Tween<double>(begin: 1.0, end: 1.04).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOut),
                ),
                child: child,
              ),
            ),
            header: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: GoogleFonts.teko(
                    color: const Color(0xFF4FD8FF),
                    fontSize: 16,
                    letterSpacing: 2,
                  ),
                ).animateReveal(delayMs: 40),
                const SizedBox(height: 4),
                Text(
                  'ULTIMET\nTODOS',
                  style: GoogleFonts.orbitron(
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    height: 0.9,
                    color: const Color(0xFF4AF6FF),
                  ),
                ).animateReveal(delayMs: 80),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Total',
                        value: '$totalTasks',
                        color: const Color(0xFF42E7FF),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatCard(
                        title: 'Pending',
                        value: '$pendingCount',
                        color: const Color(0xFFFFB545),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatCard(
                        title: 'Done',
                        value: '$doneCount',
                        color: const Color(0xFF47F57F),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatCard(
                        title: 'Rate',
                        value: '${(completionRate * 100).toStringAsFixed(0)}%',
                        color: const Color(0xFFD963FF),
                      ),
                    ),
                  ],
                ).animateReveal(delayMs: 120),
                const SizedBox(height: 12),
                const NeonField(hint: 'Search tasks...').animateReveal(delayMs: 150),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _CategoryChip(
                      label: 'All',
                      selected: selectedCategory == null,
                      onTap: () => onCategoryChanged(null),
                    ),
                    for (final category in TaskCategory.values)
                      _CategoryChip(
                        label: _categoryLabel(category),
                        selected: selectedCategory == category,
                        onTap: () => onCategoryChanged(category),
                      ),
                  ],
                ).animateReveal(delayMs: 170),
                const SizedBox(height: 14),
                if (tasks.isEmpty)
                  const NeonPanel(
                    child: SizedBox(
                      height: 240,
                      child: Center(
                        child: Text(
                          'NO TASKS FOUND\nTap + to create your first task',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF5F7FB8),
                            fontSize: 16,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                  ).animateReveal(delayMs: 220),
              ],
            ),
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];
              return Padding(
                key: ValueKey(task.id),
                padding: const EdgeInsets.only(bottom: 10),
                child: MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: ReorderableDelayedDragStartListener(
                    index: index,
                    child: TaskCard(
                      task: task,
                      onToggleDone: () => onToggleDone(task),
                      onDelete: () => onDelete(task),
                      onEdit: () => onEdit(task),
                      onChangeStartTime: () => onChangeStartTime(task),
                      onChangePriority: () => onChangePriority(task),
                    ),
                  ),
                ),
              );
            },
          ),
          Positioned(
            right: 8,
            bottom: 12,
            child: NeonFabButton(
              icon: Icons.add_rounded,
              size: 58,
              backgroundColor: const Color(0xFF28F0FF),
              foregroundColor: const Color(0xFF0B1A35),
              onTap: onAddPressed,
            ),
          ),
        ],
      ),
    );
  }
}


class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    required this.tasks,
    required this.doneCount,
    required this.pendingCount,
    required this.initialViewMonth,
    required this.initialSelectedDate,
    required this.onStateChanged,
  });

  final List<TaskItem> tasks;
  final int doneCount;
  final int pendingCount;
  final DateTime initialViewMonth;
  final DateTime initialSelectedDate;
  final Future<void> Function(DateTime viewMonth, DateTime selectedDate) onStateChanged;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _viewMonth;
  late DateTime _selectedDate;
  int _swipeDirection = 1;

  @override
  void initState() {
    super.initState();
    _viewMonth = DateTime(widget.initialViewMonth.year, widget.initialViewMonth.month, 1);
    _selectedDate = _dateOnly(widget.initialSelectedDate);
  }

  void _emitCalendarState() {
    widget.onStateChanged(_viewMonth, _selectedDate);
  }

  void _moveMonth(int delta) {
    setState(() {
      _swipeDirection = delta;
      _viewMonth = DateTime(_viewMonth.year, _viewMonth.month + delta, 1);
      final daysInMonth = DateTime(_viewMonth.year, _viewMonth.month + 1, 0).day;
      final safeDay = min(_selectedDate.day, daysInMonth);
      _selectedDate = DateTime(_viewMonth.year, _viewMonth.month, safeDay);
    });
    _emitCalendarState();
  }

  List<TaskItem> _tasksForDay(DateTime date) {
    final day = _dateOnly(date);
    return widget.tasks.where((task) => _dateOnly(task.date) == day).toList();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = _dateOnly(now);
    final daysInMonth = DateTime(_viewMonth.year, _viewMonth.month + 1, 0).day;
    final leadingBlankDays = _viewMonth.weekday - 1;
    final selectedTasks = _tasksForDay(_selectedDate);
    final doneDates = widget.tasks
        .where((task) => task.done)
        .map((task) => _dateOnly(task.date))
        .toSet();

    int streak = 0;
    var dayCursor = today;
    while (doneDates.contains(dayCursor)) {
      streak++;
      dayCursor = dayCursor.subtract(const Duration(days: 1));
    }

    final weekTotals = List<int>.filled(5, 0);
    for (final task in widget.tasks) {
      if (task.date.year == _viewMonth.year && task.date.month == _viewMonth.month) {
        final weekIndex = ((task.date.day - 1) ~/ 7).clamp(0, 4);
        weekTotals[weekIndex] += 1;
      }
    }
    final maxWeekTotal = max(1, weekTotals.reduce(max));

    final weekdayCounts = List<int>.filled(7, 0);
    for (final task in widget.tasks) {
      if (task.date.year == _viewMonth.year && task.date.month == _viewMonth.month) {
        weekdayCounts[task.date.weekday - 1] += 1;
      }
    }
    final maxWeekdayCount = max(1, weekdayCounts.reduce(max));

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 98),
        children: [
          Text(
            'ACTIVITY',
            style: GoogleFonts.orbitron(
              color: const Color(0xFF44EDFF),
              fontSize: 40,
              fontWeight: FontWeight.w800,
            ),
          ).animateReveal(delayMs: 40),
          Text(
            'CALENDAR',
            style: GoogleFonts.teko(
              color: const Color(0xFFC86BFF),
              letterSpacing: 4,
              fontSize: 18,
            ),
          ).animateReveal(delayMs: 70),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: StatCard(title: 'Streak', value: '$streak', color: const Color(0xFFFFB545))),
              const SizedBox(width: 10),
              Expanded(child: StatCard(title: 'Active', value: '${widget.pendingCount}', color: const Color(0xFF42E7FF))),
              const SizedBox(width: 10),
              Expanded(child: StatCard(title: 'Completed', value: '${widget.doneCount}', color: const Color(0xFF47F57F))),
              const SizedBox(width: 10),
              Expanded(child: StatCard(title: 'Created', value: '${widget.tasks.length}', color: const Color(0xFFD963FF))),
            ],
          ).animateReveal(delayMs: 110),
          const SizedBox(height: 12),
          GestureDetector(
            onHorizontalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) < -300) { _moveMonth(1); }
              else if ((details.primaryVelocity ?? 0) > 300) { _moveMonth(-1); }
            },
            child: NeonPanel(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => _moveMonth(-1),
                        icon: const Icon(Icons.chevron_left_rounded, color: Color(0xFF57DFFF)),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              '${_monthName(_viewMonth.month)} ${_viewMonth.year}',
                              style: GoogleFonts.orbitron(
                                color: const Color(0xFFE4F4FF),
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _selectedDate == today
                                  ? 'Today selected'
                                  : 'Selected: ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                              style: const TextStyle(color: Color(0xFF77CFF1), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _moveMonth(1),
                        icon: const Icon(Icons.chevron_right_rounded, color: Color(0xFF57DFFF)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: const [
                      Expanded(child: Center(child: Text('M', style: TextStyle(color: Color(0xFF6E86BA), fontSize: 11)))),
                      Expanded(child: Center(child: Text('T', style: TextStyle(color: Color(0xFF6E86BA), fontSize: 11)))),
                      Expanded(child: Center(child: Text('W', style: TextStyle(color: Color(0xFF6E86BA), fontSize: 11)))),
                      Expanded(child: Center(child: Text('T', style: TextStyle(color: Color(0xFF6E86BA), fontSize: 11)))),
                      Expanded(child: Center(child: Text('F', style: TextStyle(color: Color(0xFF6E86BA), fontSize: 11)))),
                      Expanded(child: Center(child: Text('S', style: TextStyle(color: Color(0xFF6E86BA), fontSize: 11)))),
                      Expanded(child: Center(child: Text('S', style: TextStyle(color: Color(0xFF6E86BA), fontSize: 11)))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    transitionBuilder: (child, animation) {
                      final isNew = child.key ==
                          ValueKey('grid-${_viewMonth.year}-${_viewMonth.month}');
                      final offsetTween = isNew
                          ? Tween<Offset>(
                              begin: Offset(_swipeDirection.toDouble() * 0.45, 0),
                              end: Offset.zero,
                            )
                          : Tween<Offset>(
                              begin: Offset(-_swipeDirection.toDouble() * 0.45, 0),
                              end: Offset.zero,
                            );
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: offsetTween.animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                            ),
                          ),
                          child: child,
                        ),
                      );
                    },
                    child: GridView.builder(
                    key: ValueKey('grid-${_viewMonth.year}-${_viewMonth.month}'),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: leadingBlankDays + daysInMonth,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                      childAspectRatio: 1.25,
                    ),
                    itemBuilder: (context, index) {
                      if (index < leadingBlankDays) {
                        return const SizedBox.shrink();
                      }

                      final day = index - leadingBlankDays + 1;
                      final date = DateTime(_viewMonth.year, _viewMonth.month, day);
                      final isToday = date == today;
                      final isSelected = date == _selectedDate;
                      final dailyCount = _tasksForDay(date).length;

                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          setState(() => _selectedDate = date);
                          _emitCalendarState();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF1DE7FF).withValues(alpha: 0.30)
                                : const Color(0xFF1A1F52),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isToday
                                  ? const Color(0xFF38F2FF)
                                  : (isSelected ? const Color(0xFF6FE6FF) : const Color(0x2236BFFF)),
                            ),
                          ),
                          child: Stack(
                            children: [
                              Center(
                                child: Text(
                                  '$day',
                                  style: TextStyle(
                                    color: isToday ? const Color(0xFF84FFFF) : const Color(0xFF7B8FC7),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (dailyCount > 0)
                                Positioned(
                                  right: 4,
                                  top: 4,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF34E8FF),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '$dailyCount',
                                        style: const TextStyle(
                                          color: Color(0xFF071A36),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  ),
                ],
              ),
            ),
          ),
          ).animateReveal(delayMs: 150),
          const SizedBox(height: 12),
          NeonPanel(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WEEKDAY INTENSITY',
                    style: GoogleFonts.orbitron(
                      fontSize: 13,
                      color: const Color(0xFFE7EEFF),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: List.generate(7, (index) {
                      final ratio = weekdayCounts[index] / maxWeekdayCount;
                      final height = 16 + (ratio * 34);
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Column(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                height: height,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  gradient: const LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [Color(0xFF22DEFF), Color(0xFF7167FF)],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _weekdayShort(index + 1),
                                style: const TextStyle(color: Color(0xFF6E86BA), fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ).animateReveal(delayMs: 180),
          const SizedBox(height: 12),
          NeonPanel(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WEEKLY ACTIVITY',
                    style: GoogleFonts.orbitron(
                      fontSize: 13,
                      color: const Color(0xFFE7EEFF),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(5, (index) {
                      final ratio = weekTotals[index] / maxWeekTotal;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Column(
                            children: [
                              Text(
                                '${weekTotals[index]}',
                                style: const TextStyle(color: Color(0xFFFF7DD4), fontSize: 11),
                              ),
                              const SizedBox(height: 4),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 240),
                                height: 16 + (ratio * 52),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [Color(0xFFFD59FF), Color(0xFF6049FF)],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'W${index + 1}',
                                style: const TextStyle(color: Color(0xFF6E86BA), fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ).animateReveal(delayMs: 210),
          const SizedBox(height: 12),
          NeonPanel(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SELECTED DAY TASKS',
                    style: GoogleFonts.orbitron(
                      fontSize: 13,
                      color: const Color(0xFFE7EEFF),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (selectedTasks.isEmpty)
                    const Text(
                      'No tasks on this day.',
                      style: TextStyle(color: Color(0xFF7D97C9)),
                    )
                  else
                    ...selectedTasks.map(
                      (task) => Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0x2A2ED7FF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0x333EDFFF)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              task.done ? Icons.check_circle : Icons.pending_outlined,
                              size: 16,
                              color: task.done ? const Color(0xFF47F57F) : const Color(0xFFFFB545),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                task.title,
                                style: const TextStyle(color: Color(0xFFE6EEFF), fontSize: 13),
                              ),
                            ),
                            Text(
                              task.startTime.format(context),
                              style: const TextStyle(color: Color(0xFF7BCFFE), fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ).animateReveal(delayMs: 240),
        ],
      ),
    );
  }
}

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({
    super.key,
    required this.habits,
    required this.onAddHabit,
    required this.onToggleDay,
    required this.onAddGoal,
    required this.onRemoveGoal,
    required this.onEditGoal,
    required this.onEditHabit,
    required this.onDeleteHabit,
  });

  final List<HabitItem> habits;
  final VoidCallback onAddHabit;
  final void Function(HabitItem habit, int day) onToggleDay;
  final void Function(HabitItem habit, String goal) onAddGoal;
  final void Function(HabitItem habit, String goal) onRemoveGoal;
  final Future<void> Function(HabitItem habit, String oldGoal, String newGoal) onEditGoal;
  final Future<void> Function(HabitItem habit) onEditHabit;
  final Future<void> Function(HabitItem habit) onDeleteHabit;

  Future<HabitItem?> _pickHabitForGoal(BuildContext context) async {
    if (habits.isEmpty) return null;
    if (habits.length == 1) return habits.first;

    return showDialog<HabitItem>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF24264F),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'SELECT HABIT',
            style: GoogleFonts.orbitron(
              color: const Color(0xFF4DEBFF),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: SizedBox(
            width: 360,
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: habits.length,
              separatorBuilder: (context, index) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final habit = habits[index];
                return ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  tileColor: const Color(0x331E2E6B),
                  leading: Icon(habit.icon, color: habit.color),
                  title: Text(
                    habit.name,
                    style: const TextStyle(color: Color(0xFFE7EEFF)),
                  ),
                  onTap: () => Navigator.pop(context, habit),
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final completed = habits.fold<int>(0, (total, h) => total + h.doneDays.length);
    final possible = max(1, habits.length * daysInMonth);
    final progress = completed / possible;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.only(bottom: 98),
            children: [
              Text(
                'HABITS',
                style: GoogleFonts.orbitron(
                  color: const Color(0xFF44EDFF),
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                ),
              ).animateReveal(delayMs: 40),
              Text(
                'TRACKER',
                style: GoogleFonts.teko(
                  color: const Color(0xFFC86BFF),
                  letterSpacing: 4,
                  fontSize: 18,
                ),
              ).animateReveal(delayMs: 70),
              const SizedBox(height: 12),
              NeonPanel(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 76,
                        height: 76,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 7,
                              backgroundColor: const Color(0x3328D3FF),
                              color: const Color(0xFF33F0FF),
                            ),
                            Center(
                              child: Text(
                                '${(progress * 100).toStringAsFixed(0)}%',
                                style: const TextStyle(
                                  color: Color(0xFF58F6FF),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Total Habits: ${habits.length}\nToday Done: ${habits.where((h) => h.doneDays.contains(now.day)).length}\nStreak Days: ${habits.fold<int>(0, (a, h) => a + h.doneDays.length)}',
                          style: GoogleFonts.teko(
                            color: const Color(0xFF94AEDE),
                            fontSize: 18,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ).animateReveal(delayMs: 110),
              const SizedBox(height: 12),
              if (habits.isEmpty)
                const NeonPanel(
                  child: SizedBox(
                    height: 120,
                    child: Center(
                      child: Text('No habits yet. Tap + to add one.'),
                    ),
                  ),
                ).animateReveal(delayMs: 150)
              else
                ...habits.asMap().entries.map((entry) => _HabitCard(
                  habit: entry.value,
                  index: entry.key,
                  daysInMonth: daysInMonth,
                  onToggleDay: onToggleDay,
                  onAddGoal: onAddGoal,
                  onRemoveGoal: onRemoveGoal,
                  onEditGoal: onEditGoal,
                  onEditHabit: onEditHabit,
                  onDeleteHabit: onDeleteHabit,
                )),
            ],
          ),
          Positioned(
            right: 8,
            bottom: 12,
            child: Column(
              children: [
                NeonFabButton(
                  icon: Icons.auto_graph,
                  size: 42,
                  backgroundColor: const Color(0xFFC355FF),
                  foregroundColor: Colors.white,
                  enabled: habits.isNotEmpty,
                  onTap: () async {
                    final selectedHabit = await _pickHabitForGoal(context);
                    if (selectedHabit == null) return;
                    if (!context.mounted) return;
                    final goal = await showDialog<String>(
                      context: context,
                      builder: (_) => const GoalDialog(),
                    );
                    if (goal != null && goal.trim().isNotEmpty) {
                      onAddGoal(selectedHabit, goal.trim());
                    }
                  },
                ),
                const SizedBox(height: 10),
                NeonFabButton(
                  icon: Icons.add_rounded,
                  size: 56,
                  backgroundColor: const Color(0xFF29F0FF),
                  foregroundColor: const Color(0xFF0A1A33),
                  onTap: onAddHabit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// _HabitCard
// ─────────────────────────────────────────────────────────────
class _HabitCard extends StatefulWidget {
  const _HabitCard({
    required this.habit,
    required this.index,
    required this.daysInMonth,
    required this.onToggleDay,
    required this.onAddGoal,
    required this.onRemoveGoal,
    required this.onEditGoal,
    required this.onEditHabit,
    required this.onDeleteHabit,
  });

  final HabitItem habit;
  final int index;
  final int daysInMonth;
  final void Function(HabitItem, int) onToggleDay;
  final void Function(HabitItem, String) onAddGoal;
  final void Function(HabitItem, String) onRemoveGoal;
  final Future<void> Function(HabitItem, String, String) onEditGoal;
  final Future<void> Function(HabitItem) onEditHabit;
  final Future<void> Function(HabitItem) onDeleteHabit;

  @override
  State<_HabitCard> createState() => _HabitCardState();
}

class _HabitCardState extends State<_HabitCard> {
  bool _showCalendar = false;

  @override
  Widget build(BuildContext context) {
    final habit = widget.habit;
    final now = DateTime.now();
    final daysInMonthLocal = widget.daysInMonth;
    final completion = (habit.doneDays.length / daysInMonthLocal).clamp(0.0, 1.0);
    final pct = (completion * 100).toStringAsFixed(0);

    int streak = 0;
    for (int d = now.day; d >= 1; d--) {
      if (habit.doneDays.contains(d)) {
        streak++;
      } else {
        break;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: NeonPanel(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HabitRing(progress: completion, color: habit.color, label: '$pct%'),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(habit.icon, color: habit.color, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                habit.name,
                                style: GoogleFonts.orbitron(
                                  color: const Color(0xFFE5EEFF),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () async {
                                final goal = await showDialog<String>(
                                  context: context,
                                  builder: (_) => const GoalDialog(),
                                );
                                if (goal != null && goal.trim().isNotEmpty) {
                                  widget.onAddGoal(habit, goal.trim());
                                }
                              },
                              icon: const Icon(Icons.add_circle_outline_rounded, size: 18, color: Color(0xFF7ED7FF)),
                              tooltip: 'Add goal',
                            ),
                            PopupMenuButton<String>(
                              color: const Color(0xFF23264F),
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  await widget.onEditHabit(habit);
                                } else if (value == 'delete') {
                                  await widget.onDeleteHabit(habit);
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit_rounded, size: 16, color: Color(0xFF6ED5FF)),
                                      SizedBox(width: 8),
                                      Text('Edit Habit', style: TextStyle(color: Color(0xFFD5E7FF))),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete_rounded, size: 16, color: Color(0xFFFF8EA6)),
                                      SizedBox(width: 8),
                                      Text('Delete Habit', style: TextStyle(color: Color(0xFFFFB7C3))),
                                    ],
                                  ),
                                ),
                              ],
                              icon: const Icon(Icons.more_horiz_rounded, size: 18, color: Color(0xFF8EA9DC)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _StatPill(
                              label: '🔥 $streak day streak',
                              color: streak > 0 ? const Color(0xFFFFAB45) : const Color(0xFF445577),
                            ),
                            const SizedBox(width: 6),
                            _StatPill(
                              label: '${habit.doneDays.length}/$daysInMonthLocal done',
                              color: habit.color.withValues(alpha: 0.80),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // day dots row
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (int day = 1; day <= daysInMonthLocal; day++)
                      GestureDetector(
                        onTap: () => widget.onToggleDay(habit, day),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 20,
                          height: 20,
                          margin: const EdgeInsets.only(right: 4),
                          decoration: BoxDecoration(
                            color: habit.doneDays.contains(day)
                                ? habit.color.withValues(alpha: 0.88)
                                : (day == now.day ? const Color(0xFF1F2F63) : const Color(0xFF0F173A)),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: day == now.day
                                  ? const Color(0xFF44EEFF)
                                  : habit.color.withValues(alpha: habit.doneDays.contains(day) ? 0 : 0.25),
                              width: day == now.day ? 1.5 : 1,
                            ),
                            boxShadow: habit.doneDays.contains(day)
                                ? [BoxShadow(color: habit.color.withValues(alpha: 0.5), blurRadius: 5)]
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (habit.goals.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'GOALS',
                  style: GoogleFonts.teko(color: const Color(0xFF6F85BB), fontSize: 12, letterSpacing: 1.5),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final goal in habit.goals)
                      Container(
                        padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
                        decoration: BoxDecoration(
                          color: const Color(0x1A2D87FF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0x55447FFF)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                goal,
                                style: const TextStyle(fontSize: 11, color: Color(0xFFAAC4FF)),
                              ),
                            ),
                            const SizedBox(width: 4),
                            // Edit button
                            GestureDetector(
                              onTap: () async {
                                final edited = await showDialog<String>(
                                  context: context,
                                  builder: (_) => GoalDialog(initialValue: goal),
                                );
                                if (edited != null && edited.trim().isNotEmpty) {
                                  await widget.onEditGoal(habit, goal, edited.trim());
                                }
                              },
                              child: const Icon(
                                Icons.edit_rounded,
                                size: 13,
                                color: Color(0xFF6ED5FF),
                              ),
                            ),
                            const SizedBox(width: 4),
                            // Delete button
                            GestureDetector(
                              onTap: () => widget.onRemoveGoal(habit, goal),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 13,
                                color: Color(0xFFFF7B95),
                              ),
                            ),
                            const SizedBox(width: 2),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
              // ── Calendar section toggle ──
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => setState(() => _showCalendar = !_showCalendar),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _showCalendar
                        ? habit.color.withValues(alpha: 0.12)
                        : const Color(0x110F2080),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: habit.color.withValues(alpha: _showCalendar ? 0.40 : 0.18),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _showCalendar
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.calendar_month_rounded,
                        size: 14,
                        color: habit.color,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _showCalendar ? 'HIDE CALENDAR' : 'FULL TRACK RECORD',
                        style: GoogleFonts.teko(
                          color: habit.color,
                          fontSize: 12,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_showCalendar) ...[
                const SizedBox(height: 10),
                _HabitMonthCalendar(
                  habit: habit,
                  now: now,
                  daysInMonth: daysInMonthLocal,
                  onToggleDay: widget.onToggleDay,
                ),
              ],
            ],
          ),
        ),
      ).animateReveal(delayMs: 150 + (widget.index * 50)),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// _HabitMonthCalendar – full monthly grid + weekly bars
// ─────────────────────────────────────────────────────────────
class _HabitMonthCalendar extends StatelessWidget {
  const _HabitMonthCalendar({
    required this.habit,
    required this.now,
    required this.daysInMonth,
    required this.onToggleDay,
  });

  final HabitItem habit;
  final DateTime now;
  final int daysInMonth;
  final void Function(HabitItem, int) onToggleDay;

  @override
  Widget build(BuildContext context) {
    // firstDay.weekday: 1=Mon … 7=Sun  →  offset 0-6
    final firstDay = DateTime(now.year, now.month, 1);
    final offset = firstDay.weekday - 1;
    final rows = ((offset + daysInMonth) / 7).ceil();
    const dayHeaders = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Day-of-week header
        Row(
          children: dayHeaders
              .map(
                (d) => Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: GoogleFonts.teko(
                        color: const Color(0xFF4D6A99),
                        fontSize: 11,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 3),
        // Calendar rows
        for (int row = 0; row < rows; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Row(
              children: List.generate(7, (col) {
                final cellIndex = row * 7 + col;
                final day = cellIndex - offset + 1;
                if (day < 1 || day > daysInMonth) {
                  return const Expanded(child: SizedBox(height: 30));
                }
                final done = habit.doneDays.contains(day);
                final isToday = day == now.day;
                final isFuture = day > now.day;
                return Expanded(
                  child: GestureDetector(
                    onTap: isFuture ? null : () => onToggleDay(habit, day),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 30,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        color: done
                            ? habit.color.withValues(alpha: 0.82)
                            : (isToday
                                ? const Color(0xFF1A2E66)
                                : const Color(0xFF0B1128)),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isToday
                              ? const Color(0xFF44EEFF)
                              : (done
                                  ? habit.color.withValues(alpha: 0.3)
                                  : const Color(0xFF182050)),
                          width: isToday ? 1.5 : 1,
                        ),
                        boxShadow: done
                            ? [
                                BoxShadow(
                                  color: habit.color.withValues(alpha: 0.45),
                                  blurRadius: 5,
                                  spreadRadius: 0.5,
                                )
                              ]
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          '$day',
                          style: TextStyle(
                            color: done
                                ? Colors.white
                                : (isFuture
                                    ? const Color(0xFF1D2B50)
                                    : (isToday
                                        ? const Color(0xFF44EEFF)
                                        : const Color(0xFF4A6A99))),
                            fontSize: 10,
                            fontWeight: done ? FontWeight.w700 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        const SizedBox(height: 12),
        _WeeklyBars(habit: habit, daysInMonth: daysInMonth, now: now),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// _WeeklyBars – animated per-week completion bars
// ─────────────────────────────────────────────────────────────
class _WeeklyBars extends StatelessWidget {
  const _WeeklyBars({
    required this.habit,
    required this.daysInMonth,
    required this.now,
  });

  final HabitItem habit;
  final int daysInMonth;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(now.year, now.month, 1);
    final offset = firstDay.weekday - 1;

    final List<List<int>> weeks = [];
    final int firstWeekEnd = min(7 - offset, daysInMonth);
    if (firstWeekEnd > 0) {
      weeks.add(List.generate(firstWeekEnd, (i) => i + 1));
    }
    int day = firstWeekEnd + 1;
    while (day <= daysInMonth) {
      final end = min(day + 6, daysInMonth);
      weeks.add(List.generate(end - day + 1, (i) => day + i));
      day = end + 1;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'WEEKLY PROGRESS',
          style: GoogleFonts.teko(
            color: const Color(0xFF4A6080),
            fontSize: 11,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 6),
        ...weeks.asMap().entries.map((e) {
          final weekDays = e.value;
          final doneCount =
              weekDays.where((d) => habit.doneDays.contains(d)).length;
          final total = weekDays.length;
          final ratio = doneCount / total;
          final hasActivity = weekDays.any((d) => d <= now.day);
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 30,
                  child: Text(
                    'W${e.key + 1}',
                    style: GoogleFonts.teko(
                      color: const Color(0xFF556288),
                      fontSize: 12,
                    ),
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      Container(
                        height: 12,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A112A),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: ratio),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOut,
                        builder: (context, v, child) => FractionallySizedBox(
                          widthFactor: v.clamp(0.0, 1.0),
                          child: Container(
                            height: 12,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  habit.color.withValues(alpha: 0.55),
                                  habit.color,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(4),
                              boxShadow: [
                                BoxShadow(
                                  color: habit.color.withValues(alpha: 0.30),
                                  blurRadius: 4,
                                )
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 28,
                  child: Text(
                    '$doneCount/$total',
                    style: TextStyle(
                      color: hasActivity
                          ? habit.color
                          : const Color(0xFF2A3A5A),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.totalTasks,
    required this.doneCount,
    required this.pendingCount,
    required this.completionRate,
    required this.habits,
    required this.tasks,
    required this.userName,
    required this.userHandle,
    required this.userAvatar,
    required this.onUpdateName,
    required this.onUpdateHandle,
    required this.onUpdateAvatar,
  });

  final int totalTasks;
  final int doneCount;
  final int pendingCount;
  final double completionRate;
  final List<HabitItem> habits;
  final List<TaskItem> tasks;
  final String userName;
  final String userHandle;
  final String userAvatar;
  final Future<void> Function(String) onUpdateName;
  final Future<void> Function(String) onUpdateHandle;
  final Future<void> Function(String) onUpdateAvatar;

  static const List<int> _xpThresholds = [
    0, 30, 80, 160, 280, 450, 680, 980, 1360, 1830, 2400
  ];
  static const List<String> _rankNames = [
    'RECRUIT', 'OPERATIVE', 'SPECIALIST', 'TACTICIAN', 'ENFORCER',
    'ELITE', 'COMMANDER', 'VETERAN', 'WARLORD', 'LEGEND', 'APEX',
  ];
  static const List<Color> _rankColors = [
    Color(0xFF7BB3FF), Color(0xFF5DFFB8), Color(0xFFFFE85D),
    Color(0xFFFF9D45), Color(0xFFFF6B6B), Color(0xFFD963FF),
    Color(0xFF44EDFF), Color(0xFFFF45A2), Color(0xFFFF8C00),
    Color(0xFFFFD700), Color(0xFFFF3EFF),
  ];
  static const List<String> _avatarOptions = [
    '⚡', '🔥', '💀', '🤖', '👾', '🦊', '🐉', '🦁',
    '🌟', '🎯', '🏆', '💎', '🚀', '⚔️', '🎮', '🧠',
  ];

  int _level(int xp) {
    for (int i = _xpThresholds.length - 1; i >= 0; i--) {
      if (xp >= _xpThresholds[i]) return i + 1;
    }
    return 1;
  }

  double _levelProgress(int xp, int lvl) {
    final start = _xpThresholds[lvl - 1];
    final end = lvl < _xpThresholds.length
        ? _xpThresholds[lvl]
        : _xpThresholds.last + 600;
    return ((xp - start) / (end - start)).clamp(0.0, 1.0);
  }

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _editName() async {
    final ctrl = TextEditingController(text: widget.userName);
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1E4A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('AGENT NAME',
            style: GoogleFonts.orbitron(
                color: const Color(0xFF44EDFF), fontSize: 14)),
        content: NeonField(controller: ctrl, hint: 'Enter your name...'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, ctrl.text.trim()),
              child: const Text('Save')),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null && result.isNotEmpty) await widget.onUpdateName(result);
  }

  Future<void> _editHandle() async {
    final ctrl = TextEditingController(text: widget.userHandle);
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1E4A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'UNIQUE USERNAME',
          style: GoogleFonts.orbitron(
            color: const Color(0xFFFFB545),
            fontSize: 14,
          ),
        ),
        content: NeonField(
          controller: ctrl,
          hint: '@your_unique_name',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null && result.isNotEmpty) {
      await widget.onUpdateHandle(result);
    }
  }

  Future<void> _pickAvatar() async {
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1E4A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('CHOOSE AVATAR',
            style: GoogleFonts.orbitron(
                color: const Color(0xFFFFB545), fontSize: 13)),
        content: SizedBox(
          width: 280,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1,
                ),
                itemCount: ProfileScreen._avatarOptions.length,
                itemBuilder: (context, i) {
                  final emoji = ProfileScreen._avatarOptions[i];
                  final selected = emoji == widget.userAvatar;
                  return GestureDetector(
                    onTap: () => Navigator.pop(context, emoji),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF2A3A7A)
                            : const Color(0xFF111840),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFF44EDFF)
                              : const Color(0xFF1E2A55),
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(emoji,
                            style: const TextStyle(fontSize: 26)),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () => Navigator.pop(context, ''),
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 16, color: Color(0xFFFF7B95)),
                label: const Text('Remove avatar',
                    style: TextStyle(
                        color: Color(0xFFFF7B95), fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) {
      await widget.onUpdateAvatar(picked.isEmpty ? '⚡' : picked);
    }
  }

  Future<void> _showPerformanceBreakdown({
    required int focusScore,
    required int taskStreak,
    required int activeHabitsToday,
    required double completionRate,
    required double habitConsistency,
  }) async {
    final taskPart = (completionRate * 70).toStringAsFixed(1);
    final habitPart = (habitConsistency * 30).toStringAsFixed(1);
    final rankLabel = focusScore >= 90
        ? 'ELITE'
        : focusScore >= 75
            ? 'PRO'
            : focusScore >= 55
                ? 'RISING'
                : 'BEGINNER';
    final percentile = focusScore.clamp(1, 99);
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1E4A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'PERFORMANCE BREAKDOWN',
          style: GoogleFonts.orbitron(
            color: const Color(0xFFFF7B95),
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Focus Score: $focusScore/100  •  $rankLabel',
              style: const TextStyle(
                color: Color(0xFFFFA3B4),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                minHeight: 10,
                value: focusScore / 100,
                backgroundColor: const Color(0xFF0F1638),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFFFF7B95),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Top $percentile% consistency zone',
              style: const TextStyle(
                color: Color(0xFFAFC4E8),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Task Completion Contribution: $taskPart',
              style: const TextStyle(color: Color(0xFFBED6FF), fontSize: 12),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                minHeight: 8,
                value: completionRate.clamp(0.0, 1.0),
                backgroundColor: const Color(0xFF0F1638),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF46B8FF),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Habit Consistency Contribution: $habitPart',
              style: const TextStyle(color: Color(0xFFBED6FF), fontSize: 12),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                minHeight: 8,
                value: habitConsistency.clamp(0.0, 1.0),
                backgroundColor: const Color(0xFF0F1638),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF47F57F),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Task Streak: $taskStreak day(s)',
              style: const TextStyle(color: Color(0xFFFFB545), fontSize: 12),
            ),
            Text(
              'Habits Completed Today: $activeHabitsToday',
              style: const TextStyle(color: Color(0xFF47F57F), fontSize: 12),
            ),
            const SizedBox(height: 12),
            const Text(
              'Formula: (task completion × 70) + (habit consistency × 30)',
              style: TextStyle(
                color: Color(0xFFAFC4E8),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final xp = widget.doneCount * 10;
    final lvl = widget._level(xp);
    final progress = widget._levelProgress(xp, lvl);
    final idx = (lvl - 1).clamp(0, ProfileScreen._rankNames.length - 1);
    final rankName = ProfileScreen._rankNames[idx];
    final rankColor = ProfileScreen._rankColors[idx];
    final xpToNext = lvl < ProfileScreen._xpThresholds.length
        ? ProfileScreen._xpThresholds[lvl] - xp
        : 0;
    const uiPrimaryText = Color(0xFFF2F7FF);
    const uiSecondaryText = Color(0xFFC7D9F8);
    const uiMutedText = Color(0xFF9BB4DD);

    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final habitConsistency = widget.habits.isEmpty
      ? 0.0
      : widget.habits
          .fold<double>(
            0,
            (total, h) =>
              total + (h.doneDays.length / daysInMonth).clamp(0.0, 1.0),
          ) /
        widget.habits.length;
    final focusScore =
      ((widget.completionRate * 0.70 + habitConsistency * 0.30) * 100)
        .clamp(0, 100)
        .round();
    final activeHabitsToday =
      widget.habits.where((h) => h.doneDays.contains(now.day)).length;

    String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    final completedDates = widget.tasks
      .where((t) => t.done)
      .map((t) => dayKey(t.date))
      .toSet();
    int taskStreak = 0;
    var cursor = now;
    while (completedDates.contains(dayKey(cursor))) {
      taskStreak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final achievements = <({IconData icon, String title, String desc, bool unlocked, Color color})>[
      (icon: Icons.flag_rounded,          title: 'FIRST BLOOD', desc: 'Complete first task',  unlocked: true,                           color: const Color(0xFF47F57F)),
      (icon: Icons.local_fire_department, title: 'ON FIRE',     desc: 'Complete 10 tasks',   unlocked: widget.doneCount >= 10,         color: const Color(0xFFFF7A2F)),
      (icon: Icons.bolt_rounded,          title: 'WIRED',       desc: 'Create 20 tasks',     unlocked: widget.totalTasks >= 20,        color: const Color(0xFFFFE84E)),
      (icon: Icons.auto_awesome,          title: 'UNSTOPPABLE', desc: 'Complete 25 tasks',   unlocked: widget.doneCount >= 25,         color: const Color(0xFFF57FFF)),
      (icon: Icons.diamond_rounded,       title: 'DIAMOND',     desc: 'Complete 50 tasks',   unlocked: widget.doneCount >= 50,         color: const Color(0xFF44EDFF)),
      (icon: Icons.workspace_premium,     title: 'CENTURION',   desc: 'Complete 100 tasks',  unlocked: widget.doneCount >= 100,        color: const Color(0xFFFFD700)),
    ];
    final unlockedCount = achievements.where((a) => a.unlocked).length;
    final unlockedRatio = achievements.isEmpty ? 0.0 : unlockedCount / achievements.length;
    final orderedAchievements = [...achievements]
      ..sort((a, b) {
        if (a.unlocked == b.unlocked) return 0;
        return a.unlocked ? -1 : 1;
      });

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 98),
        children: [
          // ── Header ───────────────────────────────
          Text('PROFILE',
            style: GoogleFonts.orbitron(
              color: const Color(0xFF44EDFF), fontSize: 38, fontWeight: FontWeight.w800),
          ).animateReveal(delayMs: 40),
          Text('DASHBOARD',
            style: GoogleFonts.teko(
              color: const Color(0xFFC86BFF), letterSpacing: 4, fontSize: 18),
          ).animateReveal(delayMs: 70),
          const SizedBox(height: 18),

          // ── Avatar + Name card ───────────────────
          NeonPanel(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _pickAvatar,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 78, height: 78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [
                              rankColor.withValues(alpha: 0.22),
                              const Color(0xFF0A1230),
                            ]),
                            border: Border.all(color: rankColor, width: 2.5),
                            boxShadow: [BoxShadow(
                              color: rankColor.withValues(alpha: 0.45),
                              blurRadius: 18, spreadRadius: 2)],
                          ),
                          child: Center(
                            child: Text(widget.userAvatar,
                              style: const TextStyle(fontSize: 36)),
                          ),
                        ),
                        Positioned(
                          right: -2, bottom: -2,
                          child: Container(
                            width: 22, height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF1A2A5C),
                              border: Border.all(
                                color: rankColor.withValues(alpha: 0.70)),
                            ),
                            child: Icon(Icons.edit_rounded,
                              size: 12, color: rankColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(widget.userName,
                                style: GoogleFonts.orbitron(
                                  color: uiPrimaryText,
                                  fontWeight: FontWeight.w800, fontSize: 18),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            GestureDetector(
                              onTap: _editName,
                              child: Icon(Icons.edit_rounded,
                                size: 15,
                                color: rankColor.withValues(alpha: 0.70)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(
                              Icons.alternate_email_rounded,
                              size: 14,
                              color: rankColor.withValues(alpha: 0.95),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                widget.userHandle,
                                style: GoogleFonts.rajdhani(
                                  color: uiSecondaryText,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            GestureDetector(
                              onTap: _editHandle,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0x1A46EDFF),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0x5546EDFF),
                                  ),
                                ),
                                child: Text(
                                  'SET',
                                  style: GoogleFonts.orbitron(
                                    color: const Color(0xFF9DEEFF),
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: rankColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: rankColor.withValues(alpha: 0.55)),
                          ),
                          child: Text('LVL $lvl  •  $rankName',
                            style: GoogleFonts.orbitron(
                              color: uiPrimaryText, fontSize: 11,
                              fontWeight: FontWeight.w700, letterSpacing: 1.5),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$xp XP  •  ${xpToNext > 0 ? "$xpToNext to next lvl" : "MAX"}',
                          style: TextStyle(
                            color: uiSecondaryText,
                            fontSize: 12,
                            fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ).animateReveal(delayMs: 90),
          const SizedBox(height: 10),

          // ── XP bar ───────────────────────────────
          NeonPanel(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('XP PROGRESS',
                        style: GoogleFonts.teko(
                          color: uiSecondaryText,
                          fontSize: 14, letterSpacing: 2),
                      ),
                      const Spacer(),
                      Text('${(progress * 100).toStringAsFixed(0)}%',
                        style: TextStyle(color: rankColor,
                          fontWeight: FontWeight.w700, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Stack(
                    children: [
                      Container(
                        height: 14,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E1744),
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 1000),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) =>
                            FractionallySizedBox(
                          widthFactor: value,
                          child: Container(
                            height: 14,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: LinearGradient(
                                colors: [
                                  rankColor.withValues(alpha: 0.70),
                                  rankColor,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: rankColor.withValues(alpha: 0.55),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ).animateReveal(delayMs: 130),
          const SizedBox(height: 10),

          // ── Stats row ────────────────────────────
          NeonPanel(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Row(
                children: [
                  _BigStat(value: '${widget.totalTasks}',
                    label: 'CREATED', color: const Color(0xFF42E7FF)),
                  _BigStat(value: '${widget.doneCount}',
                    label: 'DONE', color: const Color(0xFF47F57F)),
                  _BigStat(value: '${widget.pendingCount}',
                    label: 'PENDING', color: const Color(0xFFFFB545)),
                  _BigStat(
                    value: '${(widget.completionRate * 100).toStringAsFixed(0)}%',
                    label: 'RATE', color: const Color(0xFFD963FF)),
                ],
              ),
            ),
          ).animateReveal(delayMs: 165),
          const SizedBox(height: 10),

          // ── Performance Matrix ──────────────────
          NeonPanel(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'PERFORMANCE MATRIX',
                        style: GoogleFonts.orbitron(
                          color: const Color(0xFFFF7B95),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => _showPerformanceBreakdown(
                          focusScore: focusScore,
                          taskStreak: taskStreak,
                          activeHabitsToday: activeHabitsToday,
                          completionRate: widget.completionRate,
                          habitConsistency: habitConsistency,
                        ),
                        tooltip: 'Breakdown',
                        icon: const Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: Color(0xFFFFA3B4),
                        ),
                      ),
                      Text(
                        '$focusScore',
                        style: GoogleFonts.orbitron(
                          color: const Color(0xFFFF7B95),
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Focus score',
                    style: TextStyle(
                      color: const Color(0xFFFFBDD0),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _StatPill(
                        label: 'Task Streak: $taskStreak',
                        color: const Color(0xFFFFB545),
                      ),
                      const SizedBox(width: 6),
                      _StatPill(
                        label: 'Habits Today: $activeHabitsToday',
                        color: const Color(0xFF47F57F),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _WeeklyTrendBars(tasks: widget.tasks),
                ],
              ),
            ),
          ).animateReveal(delayMs: 185),
          const SizedBox(height: 10),

          // ── Activity heatmap ─────────────────────
          NeonPanel(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ACTIVITY',
                    style: GoogleFonts.orbitron(
                      color: const Color(0xFF44EDFF),
                      fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const Text('Last 30 days  •  task completions',
                    style: TextStyle(color: uiMutedText, fontSize: 12)),
                  const SizedBox(height: 10),
                  _ActivityHeatmap(tasks: widget.tasks),
                ],
              ),
            ),
          ).animateReveal(delayMs: 200),
          const SizedBox(height: 10),

          // ── Habits overview ──────────────────────
          if (widget.habits.isNotEmpty) ...[
            NeonPanel(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('HABIT OVERVIEW',
                      style: GoogleFonts.orbitron(
                        color: const Color(0xFFFFB545),
                        fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    ...widget.habits.map((h) {
                      final now = DateTime.now();
                      final dim =
                          DateTime(now.year, now.month + 1, 0).day;
                      final pct =
                          (h.doneDays.length / dim * 100).toStringAsFixed(0);
                      final ratio =
                          (h.doneDays.length / dim).clamp(0.0, 1.0);
                      int streak = 0;
                      for (int d = now.day; d >= 1; d--) {
                        if (h.doneDays.contains(d)) {
                          streak++;
                        } else {
                          break;
                        }
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(h.icon, color: h.color, size: 15),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(h.name,
                                    style: const TextStyle(
                                      color: uiPrimaryText,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600),
                                  ),
                                ),
                                Text('$pct%',
                                  style: TextStyle(color: h.color,
                                    fontSize: 12, fontWeight: FontWeight.w700)),
                                const SizedBox(width: 8),
                                Text('🔥 $streak',
                                  style: const TextStyle(
                                    color: Color(0xFFFFAB45), fontSize: 12)),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Stack(
                              children: [
                                Container(
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0A1128),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0, end: ratio),
                                  duration:
                                      const Duration(milliseconds: 900),
                                  curve: Curves.easeOut,
                                  builder: (context, v, child) =>
                                      FractionallySizedBox(
                                    widthFactor: v,
                                    child: Container(
                                      height: 7,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(colors: [
                                          h.color.withValues(alpha: 0.55),
                                          h.color,
                                        ]),
                                        borderRadius:
                                            BorderRadius.circular(4),
                                        boxShadow: [
                                          BoxShadow(
                                            color:
                                                h.color.withValues(alpha: 0.35),
                                            blurRadius: 4)
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ).animateReveal(delayMs: 230),
            const SizedBox(height: 10),
          ],

          // ── Achievements ─────────────────────────
          NeonPanel(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('ACHIEVEMENTS',
                        style: GoogleFonts.orbitron(
                          color: const Color(0xFFFFB545),
                          fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0x1FFFCC66),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0x66FFCC66)),
                        ),
                        child: Text(
                          '$unlockedCount/${achievements.length}',
                          style: GoogleFonts.orbitron(
                            color: const Color(0xFFFFD77A),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 8,
                      value: unlockedRatio,
                      backgroundColor: const Color(0xFF0D1537),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFFFFC15A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    unlockedCount == achievements.length
                        ? 'All achievements unlocked'
                        : '${(unlockedRatio * 100).toStringAsFixed(0)}% unlocked • unlock more by finishing tasks',
                    style: const TextStyle(color: uiMutedText, fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: orderedAchievements.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.84,
                    ),
                    itemBuilder: (context, i) {
                      final a = orderedAchievements[i];
                      return _AchievementBadge(
                        icon: a.icon, title: a.title,
                        desc: a.desc, color: a.color,
                        unlocked: a.unlocked,
                      );
                    },
                  ),
                ],
              ),
            ),
          ).animateReveal(delayMs: 260),
        ],
      ),
    );
  }
}

class CreateTaskScreen extends StatefulWidget {
  const CreateTaskScreen({super.key});

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _customDurationCtrl = TextEditingController();
  TaskPriority _priority = TaskPriority.med;
  TaskCategory _category = TaskCategory.personal;
  DateTime _date = DateTime.now();
  TimeOfDay _start = const TimeOfDay(hour: 9, minute: 0);
  Duration _duration = const Duration(hours: 1);

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _customDurationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NeonBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                  ),
                  const Spacer(),
                  Text(
                    'NEW TASK',
                    style: GoogleFonts.orbitron(
                      color: const Color(0xFF46EDFF),
                      fontWeight: FontWeight.w700,
                      fontSize: 30,
                    ),
                  ),
                  const Spacer(flex: 2),
                ],
              ),
              const SizedBox(height: 8),
              _sectionLabel('TITLE'),
              NeonField(controller: _titleCtrl, hint: 'What needs to be done?'),
              const SizedBox(height: 10),
              _sectionLabel('DESCRIPTION'),
              NeonField(controller: _descCtrl, hint: 'Add details...', maxLines: 3),
              const SizedBox(height: 10),
              _sectionLabel('PRIORITY'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TaskPriority.values
                    .map(
                      (priority) => _SelectChip(
                        label: priority.name.toUpperCase(),
                        selected: _priority == priority,
                        onTap: () => setState(() => _priority = priority),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              _sectionLabel('DUE DATE'),
              _pickerTile(
                text: '${_date.day}/${_date.month}/${_date.year}',
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now().subtract(const Duration(days: 1)),
                    lastDate: DateTime(2045),
                    initialDate: _date,
                  );
                  if (picked != null) setState(() => _date = picked);
                },
              ),
              const SizedBox(height: 10),
              _sectionLabel('START TIME'),
              _pickerTile(
                text: _start.format(context),
                onTap: () async {
                  final picked = await showTimePicker(context: context, initialTime: _start);
                  if (picked != null) setState(() => _start = picked);
                },
              ),
              const SizedBox(height: 10),
              _sectionLabel('ESTIMATED DURATION'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _durationChoice('10m', const Duration(minutes: 10)),
                  _durationChoice('30m', const Duration(minutes: 30)),
                  _durationChoice('40m', const Duration(minutes: 40)),
                  _durationChoice('1h', const Duration(hours: 1)),
                  _durationChoice('1h 30m', const Duration(minutes: 90)),
                  _durationChoice('2h', const Duration(hours: 2)),
                ],
              ),
              const SizedBox(height: 8),
              NeonField(
                controller: _customDurationCtrl,
                hint: 'Set custom duration in minutes...',
                inputType: TextInputType.number,
                onChanged: (value) {
                  final m = int.tryParse(value);
                  if (m != null && m > 0) {
                    setState(() => _duration = Duration(minutes: m));
                  }
                },
              ),
              const SizedBox(height: 10),
              _sectionLabel('CATEGORY'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TaskCategory.values
                    .map(
                      (category) => _SelectChip(
                        label: _categoryLabel(category),
                        selected: _category == category,
                        onTap: () => setState(() => _category = category),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF34EAFF),
                    foregroundColor: const Color(0xFF091A36),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    if (_titleCtrl.text.trim().isEmpty) return;
                    Navigator.pop(
                      context,
                      TaskItem(
                        id: DateTime.now().microsecondsSinceEpoch.toString(),
                        title: _titleCtrl.text.trim(),
                        description: _descCtrl.text.trim(),
                        category: _category,
                        priority: _priority,
                        date: _date,
                        startTime: _start,
                        duration: _duration,
                      ),
                    );
                  },
                  child: Text(
                    'CREATE TASK',
                    style: GoogleFonts.orbitron(fontWeight: FontWeight.w700, fontSize: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _durationChoice(String label, Duration duration) {
    return _SelectChip(
      label: label,
      selected: _duration == duration,
      onTap: () => setState(() => _duration = duration),
    );
  }

  Widget _pickerTile({required String text, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: NeonPanel(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.calendar_today_rounded, color: Color(0xFF5FCBFF), size: 18),
              const SizedBox(width: 10),
              Text(text),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        label,
        style: GoogleFonts.teko(
          color: const Color(0xFF9AB4E4),
          letterSpacing: 2.5,
          fontSize: 14,
        ),
      ),
    );
  }
}

class EditTaskDialog extends StatefulWidget {
  const EditTaskDialog({super.key, required this.task});

  final TaskItem task;

  @override
  State<EditTaskDialog> createState() => _EditTaskDialogState();
}

class _EditTaskDialogState extends State<EditTaskDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _durationCtrl;

  late TaskPriority _priority;
  late TaskCategory _category;
  late DateTime _date;
  late TimeOfDay _start;
  late Duration _duration;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.task.title);
    _descCtrl = TextEditingController(text: widget.task.description);
    _durationCtrl = TextEditingController(text: widget.task.duration.inMinutes.toString());
    _priority = widget.task.priority;
    _category = widget.task.category;
    _date = widget.task.date;
    _start = widget.task.startTime;
    _duration = widget.task.duration;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF272752),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text('EDIT TASK', style: GoogleFonts.orbitron(color: const Color(0xFF50EEFF))),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeonField(controller: _titleCtrl, hint: 'Task title'),
              const SizedBox(height: 8),
              NeonField(controller: _descCtrl, hint: 'Description', maxLines: 3),
              const SizedBox(height: 8),
              DropdownButtonFormField<TaskCategory>(
                initialValue: _category,
                items: TaskCategory.values
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(_categoryLabel(category)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
                decoration: _dialogInputDecoration('Category'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<TaskPriority>(
                initialValue: _priority,
                items: TaskPriority.values
                    .map(
                      (priority) => DropdownMenuItem(
                        value: priority,
                        child: Text(priority.name.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _priority = value);
                },
                decoration: _dialogInputDecoration('Priority'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          firstDate: DateTime.now().subtract(const Duration(days: 365)),
                          lastDate: DateTime(2045),
                          initialDate: _date,
                        );
                        if (picked != null) setState(() => _date = picked);
                      },
                      icon: const Icon(Icons.calendar_today_rounded, size: 16),
                      label: Text('${_date.day}/${_date.month}/${_date.year}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showTimePicker(context: context, initialTime: _start);
                        if (picked != null) setState(() => _start = picked);
                      },
                      icon: const Icon(Icons.access_time_rounded, size: 16),
                      label: Text(_start.format(context)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              NeonField(
                controller: _durationCtrl,
                hint: 'Duration (minutes)',
                inputType: TextInputType.number,
                onChanged: (value) {
                  final minutes = int.tryParse(value);
                  if (minutes != null && minutes > 0) {
                    _duration = Duration(minutes: minutes);
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            final title = _titleCtrl.text.trim();
            final minutes = int.tryParse(_durationCtrl.text.trim()) ?? _duration.inMinutes;
            if (title.isEmpty) return;
            Navigator.pop(
              context,
              TaskItem(
                id: widget.task.id,
                title: title,
                description: _descCtrl.text.trim(),
                category: _category,
                priority: _priority,
                startTime: _start,
                duration: Duration(minutes: max(1, minutes)),
                date: _date,
                done: widget.task.done,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  InputDecoration _dialogInputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF9AB4E4)),
      filled: true,
      fillColor: const Color(0x66313868),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0x3343B8FF)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0x3343B8FF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF40E8FF), width: 1.2),
      ),
    );
  }
}

class ChangePriorityDialog extends StatefulWidget {
  const ChangePriorityDialog({super.key, required this.initialPriority});

  final TaskPriority initialPriority;

  @override
  State<ChangePriorityDialog> createState() => _ChangePriorityDialogState();
}

class _ChangePriorityDialogState extends State<ChangePriorityDialog> {
  late TaskPriority _priority;

  @override
  void initState() {
    super.initState();
    _priority = widget.initialPriority;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF272752),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text('CHANGE PRIORITY', style: GoogleFonts.orbitron(color: const Color(0xFFFFB545))),
      content: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: TaskPriority.values
            .map(
              (priority) => _SelectChip(
                label: priority.name.toUpperCase(),
                selected: _priority == priority,
                onTap: () => setState(() => _priority = priority),
              ),
            )
            .toList(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(context, _priority), child: const Text('Apply')),
      ],
    );
  }
}

class CreateHabitDialog extends StatefulWidget {
  const CreateHabitDialog({super.key});

  @override
  State<CreateHabitDialog> createState() => _CreateHabitDialogState();
}

class _CreateHabitDialogState extends State<CreateHabitDialog> {
  final _nameCtrl = TextEditingController();
  IconData _icon = Icons.fitness_center;
  Color _color = const Color(0xFF30E9FF);

  final List<IconData> _icons = const [
    Icons.flight,
    Icons.bed,
    Icons.gps_fixed,
    Icons.brush,
    Icons.access_alarm,
    Icons.self_improvement,
    Icons.visibility,
    Icons.fitness_center,
    Icons.nightlight,
    Icons.menu_book,
    Icons.water_drop,
    Icons.electric_bolt,
    Icons.apple,
    Icons.yard,
    Icons.school,
  ];

  final List<Color> _colors = const [
    Color(0xFF30E9FF),
    Color(0xFF9D5CFF),
    Color(0xFFFF0BB0),
    Color(0xFF19D663),
    Color(0xFFAF7A3D),
    Color(0xFF5A5FFF),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF272752),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text('NEW HABIT', style: GoogleFonts.orbitron(color: const Color(0xFF50EEFF))),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NeonField(controller: _nameCtrl, hint: 'Habit name...'),
            const SizedBox(height: 10),
            Text('ICON', style: GoogleFonts.teko(letterSpacing: 2, color: const Color(0xFF88A5DA))),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _icons
                  .map(
                    (icon) => _IconPick(
                      icon: icon,
                      selected: _icon == icon,
                      onTap: () => setState(() => _icon = icon),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 10),
            Text('COLOR', style: GoogleFonts.teko(letterSpacing: 2, color: const Color(0xFF88A5DA))),
            Wrap(
              spacing: 8,
              children: _colors
                  .map(
                    (color) => GestureDetector(
                      onTap: () => setState(() => _color = color),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _color == color ? Colors.white : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            if (_nameCtrl.text.trim().isEmpty) return;
            Navigator.pop(
              context,
              HabitItem(
                id: DateTime.now().microsecondsSinceEpoch.toString(),
                name: _nameCtrl.text.trim(),
                icon: _icon,
                color: _color,
              ),
            );
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}

class EditHabitDialog extends StatefulWidget {
  const EditHabitDialog({super.key, required this.habit});

  final HabitItem habit;

  @override
  State<EditHabitDialog> createState() => _EditHabitDialogState();
}

class _EditHabitDialogState extends State<EditHabitDialog> {
  late final TextEditingController _nameCtrl;
  late IconData _icon;
  late Color _color;

  final List<IconData> _icons = const [
    Icons.flight,
    Icons.bed,
    Icons.gps_fixed,
    Icons.brush,
    Icons.access_alarm,
    Icons.self_improvement,
    Icons.visibility,
    Icons.fitness_center,
    Icons.nightlight,
    Icons.menu_book,
    Icons.water_drop,
    Icons.electric_bolt,
    Icons.apple,
    Icons.yard,
    Icons.school,
  ];

  final List<Color> _colors = const [
    Color(0xFF30E9FF),
    Color(0xFF9D5CFF),
    Color(0xFFFF0BB0),
    Color(0xFF19D663),
    Color(0xFFAF7A3D),
    Color(0xFF5A5FFF),
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.habit.name);
    _icon = widget.habit.icon;
    _color = widget.habit.color;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF272752),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text('EDIT HABIT', style: GoogleFonts.orbitron(color: const Color(0xFF50EEFF))),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NeonField(controller: _nameCtrl, hint: 'Habit name...'),
            const SizedBox(height: 10),
            Text('ICON', style: GoogleFonts.teko(letterSpacing: 2, color: const Color(0xFF88A5DA))),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _icons
                  .map(
                    (icon) => _IconPick(
                      icon: icon,
                      selected: _icon == icon,
                      onTap: () => setState(() => _icon = icon),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 10),
            Text('COLOR', style: GoogleFonts.teko(letterSpacing: 2, color: const Color(0xFF88A5DA))),
            Wrap(
              spacing: 8,
              children: _colors
                  .map(
                    (color) => GestureDetector(
                      onTap: () => setState(() => _color = color),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _color == color ? Colors.white : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            if (_nameCtrl.text.trim().isEmpty) return;
            Navigator.pop(
              context,
              HabitItem(
                id: widget.habit.id,
                name: _nameCtrl.text.trim(),
                icon: _icon,
                color: _color,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class GoalDialog extends StatefulWidget {
  const GoalDialog({super.key, this.initialValue});

  final String? initialValue;

  @override
  State<GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<GoalDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue ?? '');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  bool get _isEdit => widget.initialValue != null;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF272752),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        _isEdit ? 'EDIT GOAL' : 'NEW GOAL',
        style: GoogleFonts.orbitron(color: const Color(0xFFFFB545)),
      ),
      content: NeonField(controller: _ctrl, hint: 'Goal description...'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(context, _ctrl.text),
          child: Text(_isEdit ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}

class NeonBackground extends StatelessWidget {
  const NeonBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF090D2F),
            Color(0xFF11164A),
            Color(0xFF0A133C),
            Color(0xFF0B1031),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _StarPainter())),
          Positioned(
            top: -120,
            left: -80,
            child: _glowBlob(const Color(0x3329F0FF), 280),
          ),
          Positioned(
            right: -120,
            bottom: 80,
            child: _glowBlob(const Color(0x33C657FF), 260),
          ),
          child,
        ],
      ),
    );
  }

  Widget _glowBlob(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(color: color, blurRadius: 70, spreadRadius: 10),
        ],
      ),
    );
  }
}

// ── Habit ring painter ────────────────────────────────────────────────────────
class _HabitRingPainter extends CustomPainter {
  const _HabitRingPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    const strokeW = 9.0;

    // track
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi,
      false,
      Paint()
        ..color = color.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round,
    );

    if (progress > 0) {
      // glow layer
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        2 * pi * progress,
        false,
        Paint()
          ..color = color.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW + 6
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      // solid arc
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        2 * pi * progress,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round,
      );
      // bright highlight
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        2 * pi * progress,
        false,
        Paint()
          ..color = Color.lerp(color, Colors.white, 0.6)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW * 0.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HabitRingPainter old) =>
      old.progress != progress || old.color != color;
}

// ── Animated habit ring ───────────────────────────────────────────────────────
class _HabitRing extends StatelessWidget {
  const _HabitRing({required this.progress, required this.color, required this.label});
  final double progress;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return SizedBox(
          width: 76,
          height: 76,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _HabitRingPainter(progress: value, color: color)),
              Center(
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class NeonReveal extends StatelessWidget {
  const NeonReveal({
    super.key,
    required this.child,
    this.delayMs = 0,
  });

  final Widget child;
  final int delayMs;

  @override
  Widget build(BuildContext context) {
    const totalMs = 950;
    final delay = (delayMs / totalMs).clamp(0.0, 0.85);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: totalMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        final t = ((value - delay) / (1 - delay)).clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 14),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

extension _RevealWidgetExtension on Widget {
  Widget animateReveal({required int delayMs}) {
    return NeonReveal(delayMs: delayMs, child: this);
  }
}

class _StarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paints = [
      Paint()..color = const Color(0x5528DAFF),
      Paint()..color = const Color(0x55EC55FF),
      Paint()..color = const Color(0x55FF4AA2),
    ];
    for (int i = 0; i < 40; i++) {
      final x = (i * 37 % 100) / 100 * size.width;
      final y = (i * 23 % 100) / 100 * size.height;
      final radius = (i % 3 + 1).toDouble();
      canvas.drawCircle(Offset(x, y), radius, paints[i % paints.length]);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class NeonPanel extends StatelessWidget {
  const NeonPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0x88212757),
        border: Border.all(color: const Color(0x3B36C6FF)),
      ),
      child: child,
    );
  }
}

class NeonField extends StatelessWidget {
  const NeonField({
    super.key,
    this.controller,
    required this.hint,
    this.maxLines = 1,
    this.inputType,
    this.onChanged,
  });

  final TextEditingController? controller;
  final String hint;
  final int maxLines;
  final TextInputType? inputType;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: inputType,
      onChanged: onChanged,
      style: const TextStyle(color: Color(0xFFDDEBFF)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF6078AA)),
        filled: true,
        fillColor: const Color(0x66313868),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0x3343B8FF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0x3343B8FF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF40E8FF), width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.color,
  });

  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 74,
      decoration: BoxDecoration(
        color: const Color(0x7E1C2458),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: GoogleFonts.orbitron(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 22,
            ),
          ),
          Text(title, style: const TextStyle(color: Color(0xFF6984B8), fontSize: 12)),
        ],
      ),
    );
  }
}

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onToggleDone,
    required this.onDelete,
    required this.onEdit,
    required this.onChangeStartTime,
    required this.onChangePriority,
  });

  final TaskItem task;
  final Future<void> Function() onToggleDone;
  final Future<void> Function() onDelete;
  final Future<void> Function() onEdit;
  final Future<void> Function() onChangeStartTime;
  final Future<void> Function() onChangePriority;

  Future<void> _openActions(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierColor: const Color(0xB4070A22),
      builder: (dialogContext) {
        return Dialog(
          elevation: 0,
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 470),
            decoration: BoxDecoration(
              color: const Color(0xEE282A56),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0x4437E5FF)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x5521D8FF),
                  blurRadius: 24,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0x5555D8FF),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Text(
                    task.title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.orbitron(
                      color: const Color(0xFFE8F2FF),
                      fontWeight: FontWeight.w700,
                      fontSize: 21,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Scheduled: ${task.startTime.format(context)}',
                    style: const TextStyle(color: Color(0xFF66D9FF), fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0x3328DFFF),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0x333EDFFF)),
                    ),
                    child: Text(
                      'TASK ACTIONS',
                      style: GoogleFonts.teko(
                        color: const Color(0xFF8FD5FF),
                        letterSpacing: 2.2,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _TaskActionTile(
                    icon: Icons.edit_rounded,
                    label: 'Edit Task',
                    color: const Color(0xFF35D8FF),
                    onTap: () async {
                      Navigator.pop(dialogContext);
                      await onEdit();
                    },
                  ),
                  _TaskActionTile(
                    icon: task.done ? Icons.restart_alt_rounded : Icons.check_circle_rounded,
                    label: task.done ? 'Mark as Pending' : 'Mark as Complete',
                    color: const Color(0xFF43F683),
                    onTap: () async {
                      Navigator.pop(dialogContext);
                      await onToggleDone();
                    },
                  ),
                  _TaskActionTile(
                    icon: Icons.schedule_rounded,
                    label: 'Change Start Time',
                    color: const Color(0xFFA66BFF),
                    onTap: () async {
                      Navigator.pop(dialogContext);
                      await onChangeStartTime();
                    },
                  ),
                  _TaskActionTile(
                    icon: Icons.priority_high_rounded,
                    label: 'Change Priority',
                    color: const Color(0xFFFFB545),
                    onTap: () async {
                      Navigator.pop(dialogContext);
                      await onChangePriority();
                    },
                  ),
                  _TaskActionTile(
                    icon: Icons.delete_rounded,
                    label: 'Delete Task',
                    color: const Color(0xFFFF4FAF),
                    destructive: true,
                    onTap: () async {
                      Navigator.pop(dialogContext);
                      await onDelete();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final priorityColor = switch (task.priority) {
      TaskPriority.low => const Color(0xFF3DDF73),
      TaskPriority.med => const Color(0xFF3ECFFF),
      TaskPriority.high => const Color(0xFFFFB545),
      TaskPriority.urgent => const Color(0xFFFF3AA5),
    };

    return _InteractiveCard(
      onTap: () => onToggleDone(),
      child: ListTile(
        leading: Icon(
          task.done ? Icons.check_circle : Icons.radio_button_unchecked,
          color: task.done ? const Color(0xFF42FF8D) : const Color(0xFF758EC2),
        ),
        title: Text(
          task.title,
          style: GoogleFonts.orbitron(
            color: Colors.white,
            decoration: task.done ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (task.description.isNotEmpty)
              Text(task.description, style: const TextStyle(color: Color(0xFF7390C6))),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              children: [
                _TinyTag(text: task.priority.name.toUpperCase(), color: priorityColor),
                _TinyTag(text: _categoryLabel(task.category), color: const Color(0xFF42CFFF)),
                _TinyTag(text: task.startTime.format(context), color: const Color(0xFF8E5EFF)),
                _TinyTag(text: '${task.duration.inMinutes}m', color: const Color(0xFFDD5AFF)),
              ],
            ),
          ],
        ),
        trailing: IconButton(
          onPressed: () => _openActions(context),
          icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF8BA3D6)),
        ),
      ),
    );
  }
}

class _InteractiveCard extends StatefulWidget {
  const _InteractiveCard({required this.child, required this.onTap});

  final Widget child;
  final Future<void> Function() onTap;

  @override
  State<_InteractiveCard> createState() => _InteractiveCardState();
}

class _InteractiveCardState extends State<_InteractiveCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final borderColor = _hovered
        ? const Color(0x6637E5FF)
        : const Color(0x3B36C6FF);
    final bgColor = _pressed
        ? const Color(0xAA27306B)
        : const Color(0x88212757);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: () => widget.onTap(),
        child: AnimatedScale(
          duration: const Duration(milliseconds: 120),
          scale: _pressed ? 0.988 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: bgColor,
              border: Border.all(color: borderColor),
              boxShadow: _hovered
                  ? const [
                      BoxShadow(
                        color: Color(0x3327D8FF),
                        blurRadius: 16,
                        spreadRadius: 0.5,
                      ),
                    ]
                  : const [],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _TaskActionTile extends StatelessWidget {
  const _TaskActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Future<void> Function() onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: destructive ? const Color(0x2E571B49) : const Color(0x262F3C77),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        leading: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        title: Text(
          label,
          style: GoogleFonts.orbitron(
            color: destructive ? const Color(0xFFFFC8E8) : const Color(0xFFE6EEFF),
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: destructive ? const Color(0x99FF4FAF) : const Color(0x667B97C8),
        ),
        onTap: onTap,
        dense: true,
        visualDensity: const VisualDensity(vertical: -1),
      ),
    );
  }
}

class _TinyTag extends StatelessWidget {
  const _TinyTag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.40)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _WeeklyTrendBars extends StatelessWidget {
  const _WeeklyTrendBars({required this.tasks});

  final List<TaskItem> tasks;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));

    String dayKey(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    final Map<String, int> dailyDone = {};
    for (final t in tasks) {
      if (t.done) {
        final key = dayKey(t.date);
        dailyDone[key] = (dailyDone[key] ?? 0) + 1;
      }
    }

    final labels = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final values = List<int>.generate(7, (i) {
      final d = weekStart.add(Duration(days: i));
      return dailyDone[dayKey(d)] ?? 0;
    });
    final maxValue = max(1, values.reduce(max));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'THIS WEEK',
          style: GoogleFonts.teko(
            color: const Color(0xFFAEC4E8),
            fontSize: 13,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(7, (i) {
            final ratio = values[i] / maxValue;
            final isToday = i == now.weekday - 1;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                      height: 8 + (ratio * 30),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: isToday
                              ? const [Color(0xFFFF7B95), Color(0xFFFFA3B4)]
                              : const [Color(0xFF2E3E6A), Color(0xFF5E74AF)],
                        ),
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: isToday
                            ? const [
                                BoxShadow(
                                  color: Color(0x55FF7B95),
                                  blurRadius: 8,
                                )
                              ]
                            : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      labels[i],
                      style: TextStyle(
                        color: isToday
                            ? const Color(0xFFFF7B95)
                            : const Color(0xFF9BB4DD),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// _ActivityHeatmap  –  last 30-day task completion grid
// ─────────────────────────────────────────────────────────────
class _ActivityHeatmap extends StatelessWidget {
  const _ActivityHeatmap({required this.tasks});

  final List<TaskItem> tasks;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final Map<String, int> counts = {};
    for (final t in tasks) {
      if (t.done) {
        final key =
            '${t.date.year}-${t.date.month.toString().padLeft(2, "0")}-${t.date.day.toString().padLeft(2, "0")}';
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    const int days = 30;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text('30d ago', style: TextStyle(color: Color(0xFF9BB4DD), fontSize: 11)),
            Text('today',   style: TextStyle(color: Color(0xFF9BB4DD), fontSize: 11)),
          ],
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, constraints) {
            const int cols = 6;
            final cellW = (constraints.maxWidth - (cols - 1) * 3) / cols;
            return Wrap(
              spacing: 3,
              runSpacing: 3,
              children: List.generate(days, (i) {
                final day = now.subtract(Duration(days: days - 1 - i));
                final key =
                    '${day.year}-${day.month.toString().padLeft(2, "0")}-${day.day.toString().padLeft(2, "0")}';
                final count = counts[key] ?? 0;
                final isToday = i == days - 1;
                final intensity = count == 0 ? 0 : count == 1 ? 1 : count <= 3 ? 2 : 3;
                const colors = [
                  Color(0xFF0A1128),
                  Color(0xFF1B4D3E),
                  Color(0xFF27AE6E),
                  Color(0xFF47F57F),
                ];
                return Tooltip(
                  message: count == 0
                      ? '${day.day}/${day.month} – no tasks'
                      : '${day.day}/${day.month} – $count task${count > 1 ? "s" : ""}',
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: cellW,
                    height: 18,
                    decoration: BoxDecoration(
                      color: colors[intensity],
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(
                        color: isToday
                            ? const Color(0xFF44EEFF)
                            : colors[intensity].withValues(alpha: 0.4),
                        width: isToday ? 1.5 : 1,
                      ),
                      boxShadow: intensity > 0
                          ? [BoxShadow(
                              color: colors[intensity].withValues(alpha: 0.35),
                              blurRadius: 4)]
                          : null,
                    ),
                  ),
                );
              }),
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('Less', style: TextStyle(color: Color(0xFF9BB4DD), fontSize: 11)),
            const SizedBox(width: 6),
            for (final c in const [
              Color(0xFF0A1128),
              Color(0xFF1B4D3E),
              Color(0xFF27AE6E),
              Color(0xFF47F57F),
            ])
              Container(
                width: 12, height: 12,
                margin: const EdgeInsets.only(right: 3),
                decoration: BoxDecoration(
                  color: c, borderRadius: BorderRadius.circular(2)),
              ),
            const Text('More', style: TextStyle(color: Color(0xFF9BB4DD), fontSize: 11)),
          ],
        ),
      ],
    );
  }
}

class _BigStat extends StatelessWidget {
  const _BigStat({required this.value, required this.label, required this.color});
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 22,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.teko(
              color: color.withValues(alpha: 0.9),
              fontSize: 14,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementBadge extends StatefulWidget {
  const _AchievementBadge({
    required this.icon,
    required this.title,
    required this.desc,
    required this.color,
    required this.unlocked,
  });

  final IconData icon;
  final String title;
  final String desc;
  final Color color;
  final bool unlocked;

  @override
  State<_AchievementBadge> createState() => _AchievementBadgeState();
}

class _AchievementBadgeState extends State<_AchievementBadge>
    with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _unlockBurst;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);
    _unlockBurst = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    if (widget.unlocked) {
      _unlockBurst.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _AchievementBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.unlocked && widget.unlocked) {
      _unlockBurst
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _unlockBurst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulse, _unlockBurst]),
      builder: (context, child) {
        final pulseValue = widget.unlocked ? _pulse.value : 0.0;
        final burstValue = widget.unlocked ? _unlockBurst.value : 0.0;
        final iconScale = 1 + (pulseValue * 0.07) + ((1 - burstValue) * 0.14 * burstValue);
        final cardScale = 1 + (sin(burstValue * pi) * 0.055);
        final titleGlow = 2 + (pulseValue * 6);
        final burstGlow = sin(burstValue * pi).clamp(0.0, 1.0);

        return Transform.scale(
          scale: cardScale,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (widget.unlocked && burstGlow > 0.01)
                IgnorePointer(
                  child: Container(
                    width: 78 + (burstGlow * 22),
                    height: 78 + (burstGlow * 22),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: widget.color.withValues(alpha: 0.16 * (1 - burstValue)),
                        width: 2,
                      ),
                    ),
                  ),
                ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 320),
                decoration: BoxDecoration(
                  color: widget.unlocked
                      ? widget.color.withValues(alpha: 0.10)
                      : const Color(0xFF0A1033),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: widget.unlocked
                        ? widget.color.withValues(alpha: 0.55)
                        : const Color(0xFF1C2650),
                    width: widget.unlocked ? 1.5 : 1,
                  ),
                  boxShadow: widget.unlocked
                      ? [
                          BoxShadow(
                            color: widget.color.withValues(
                              alpha: 0.20 + (pulseValue * 0.25) + (burstGlow * 0.18),
                            ),
                            blurRadius: 10 + (pulseValue * 8) + (burstGlow * 10),
                          )
                        ]
                      : null,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: widget.unlocked
                                ? widget.color.withValues(alpha: 0.20)
                                : const Color(0xFF1A254D),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: widget.unlocked
                                  ? widget.color.withValues(alpha: 0.40)
                                  : const Color(0xFF2C3D70),
                            ),
                          ),
                          child: Text(
                            widget.unlocked ? 'UNLOCKED' : 'LOCKED',
                            style: TextStyle(
                              color: widget.unlocked
                                  ? widget.color
                                  : const Color(0xFF8CA6D1),
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.scale(
                            scale: iconScale,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: widget.unlocked
                                    ? widget.color.withValues(alpha: 0.20)
                                    : const Color(0xFF111B40),
                                border: Border.all(
                                  color: widget.unlocked
                                      ? widget.color.withValues(alpha: 0.60)
                                      : const Color(0xFF1E2C55),
                                ),
                              ),
                              child: Icon(
                                widget.unlocked
                                    ? widget.icon
                                    : Icons.lock_outline_rounded,
                                color: widget.unlocked
                                    ? widget.color
                                    : const Color(0xFF3A4C75),
                                size: 22,
                              ),
                            ),
                          ),
                          if (widget.unlocked)
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: widget.color,
                                  boxShadow: [
                                    BoxShadow(
                                      color: widget.color.withValues(
                                          alpha: 0.45 + (pulseValue * 0.35) + (burstGlow * 0.15)),
                                      blurRadius: 6 + (pulseValue * 4) + (burstGlow * 4),
                                    )
                                  ],
                                ),
                                child: const Icon(
                                  Icons.check,
                                  size: 10,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Text(
                            widget.title,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.orbitron(
                              color: widget.unlocked
                                  ? widget.color
                                  : const Color(0xFF8CA6D1),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              shadows: widget.unlocked
                                  ? [
                                      Shadow(
                                        color: widget.color.withValues(alpha: 0.65),
                                        blurRadius: titleGlow + (burstGlow * 5),
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                          if (widget.unlocked)
                            Positioned(
                              right: 0,
                              child: Opacity(
                                opacity: 0.35 + (pulseValue * 0.55),
                                child: Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 10 + (burstGlow * 2),
                                  color: widget.color.withValues(alpha: 0.95),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.desc,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.unlocked
                              ? const Color(0xFFBFD6FF)
                              : const Color(0xFF7C96C2),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SelectChip extends StatelessWidget {
  const _SelectChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: selected ? const Color(0x6636DEFF) : const Color(0x55242A58),
          border: Border.all(
            color: selected ? const Color(0xFF43EEFF) : const Color(0x333BC2FF),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFFDEFCFF) : const Color(0xFF8099CB),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0x5536DEFF) : const Color(0x55242952),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? const Color(0xFF43EEFF) : const Color(0x332E9FFF),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFFDAFCFF) : const Color(0xFF90A8D6),
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _TapScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: 76,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [Color(0xFF2BE8FF), Color(0xFF43BCFF)],
                )
              : null,
          color: active ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          boxShadow: active
              ? const [
                  BoxShadow(
                    color: Color(0x662EE8FF),
                    blurRadius: 18,
                    spreadRadius: 0.4,
                  ),
                ]
              : const [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: active ? const Color(0xFF071431) : const Color(0xFF728CBC), size: 20),
            Text(
              label,
              style: TextStyle(
                color: active ? const Color(0xFF071431) : const Color(0xFF728CBC),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.only(top: 2),
              width: active ? 14 : 0,
              height: 2,
              decoration: BoxDecoration(
                color: const Color(0xFF07203E),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconPick extends StatelessWidget {
  const _IconPick({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: selected ? const Color(0x6636DEFF) : const Color(0x55242A58),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? const Color(0xFF43EEFF) : const Color(0x333BC2FF)),
        ),
        child: Icon(icon, size: 16, color: selected ? const Color(0xFFDEFCFF) : const Color(0xFF88A1D4)),
      ),
    );
  }
}

class _TapScale extends StatefulWidget {
  const _TapScale({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<_TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<_TapScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 110),
        scale: _pressed ? 0.95 : 1,
        child: widget.child,
      ),
    );
  }
}

class NeonFabButton extends StatefulWidget {
  const NeonFabButton({
    super.key,
    required this.icon,
    required this.size,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final double size;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onTap;
  final bool enabled;

  @override
  State<NeonFabButton> createState() => _NeonFabButtonState();
}

class _NeonFabButtonState extends State<NeonFabButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disabled = !widget.enabled;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        onTapDown: disabled ? null : (_) => setState(() => _pressed = true),
        onTapCancel: disabled ? null : () => setState(() => _pressed = false),
        onTapUp: disabled ? null : (_) => setState(() => _pressed = false),
        onTap: disabled ? null : widget.onTap,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 110),
          scale: _pressed ? 0.93 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: disabled
                  ? widget.backgroundColor.withValues(alpha: 0.35)
                  : widget.backgroundColor,
              boxShadow: [
                BoxShadow(
                  color: disabled
                      ? widget.backgroundColor.withValues(alpha: 0.10)
                      : widget.backgroundColor.withValues(alpha: _hovered ? 0.62 : 0.42),
                  blurRadius: _hovered ? 20 : 14,
                  spreadRadius: _hovered ? 1 : 0,
                ),
              ],
            ),
            child: Icon(
              widget.icon,
              color: disabled
                  ? widget.foregroundColor.withValues(alpha: 0.45)
                  : widget.foregroundColor,
              size: widget.size > 50 ? 30 : 20,
            ),
          ),
        ),
      ),
    );
  }
}

String _categoryLabel(TaskCategory category) {
  return switch (category) {
    TaskCategory.personal => 'Personal',
    TaskCategory.work => 'Work',
    TaskCategory.health => 'Health',
    TaskCategory.shopping => 'Shopping',
    TaskCategory.study => 'Study',
    TaskCategory.other => 'Other',
  };
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String _weekdayShort(int weekday) {
  const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  return names[(weekday - 1).clamp(0, 6)];
}

String _monthName(int month) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return months[month - 1];
}
