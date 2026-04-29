class CategoryItem {
  final String id;
  final String name;

  CategoryItem({required this.id, required this.name});

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory CategoryItem.fromJson(Map<String, dynamic> json) => CategoryItem(
    id: json['id'],
    name: json['name'],
  );
}