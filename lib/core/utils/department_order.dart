List<T> sortBolivianDepartmentsFirst<T>(
  List<T> departments,
  String Function(T) nameOf,
) {
  final indexedDepartments = departments.asMap().entries.toList();
  indexedDepartments.sort((left, right) {
    final priority = _priority(nameOf(left.value))
        .compareTo(_priority(nameOf(right.value)));
    return priority == 0 ? left.key.compareTo(right.key) : priority;
  });
  return indexedDepartments.map((entry) => entry.value).toList();
}

int _priority(String name) => switch (name.trim().toLowerCase()) {
  'cochabamba' => 0,
  'santa cruz' => 1,
  'la paz' => 2,
  _ => 3,
};
