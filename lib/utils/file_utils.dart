import 'dart:io';

class FileUtils {
  static String? getTempDir() {
    return Directory.systemTemp.path;
  }
}