import 'dart:collection';
import '../models/navigation_data.dart';

class DataQueue {
  final Queue<NavigationData> _queue = Queue<NavigationData>();
  final int maxSize;
  
  DataQueue({this.maxSize = 100});
  
  void add(NavigationData data) {
    _queue.add(data);
    if (_queue.length > maxSize) {
      _queue.removeFirst();
    }
  }
  
  NavigationData? remove() {
    if (_queue.isEmpty) return null;
    return _queue.removeFirst();
  }
  
  bool get isEmpty => _queue.isEmpty;
  
  bool get isNotEmpty => _queue.isNotEmpty;
  
  int get length => _queue.length;
  
  void clear() {
    _queue.clear();
  }
  
  List<NavigationData> getAll() {
    return List.unmodifiable(_queue);
  }
}

