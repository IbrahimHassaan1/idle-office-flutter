class DepartmentState {
  final String id;
  final int level;
  final bool isUnlocked;
  final bool hasManager;
  final int currentMilestoneIndex;

  const DepartmentState({
    required this.id,
    this.level = 0,
    this.isUnlocked = false,
    this.hasManager = false,
    this.currentMilestoneIndex = 0,
  });

  DepartmentState copyWith({
    String? id,
    int? level,
    bool? isUnlocked,
    bool? hasManager,
    int? currentMilestoneIndex,
  }) {
    return DepartmentState(
      id: id ?? this.id,
      level: level ?? this.level,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      hasManager: hasManager ?? this.hasManager,
      currentMilestoneIndex: currentMilestoneIndex ?? this.currentMilestoneIndex,
    );
  }

  factory DepartmentState.fromJson(Map<String, dynamic> json) {
    return DepartmentState(
      id: json['id'] as String,
      level: json['level'] as int,
      isUnlocked: json['isUnlocked'] as bool,
      hasManager: json['hasManager'] as bool,
      currentMilestoneIndex: (json['currentMilestoneIndex'] as int?) ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'level': level,
    'isUnlocked': isUnlocked,
    'hasManager': hasManager,
    'currentMilestoneIndex': currentMilestoneIndex,
  };
}
