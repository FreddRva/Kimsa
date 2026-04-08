import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../data/models/category_model.dart';

import '../core/config/app_config.dart';

class CategoryProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<CategoryModel> _categories = [];
  bool _isLoading = false;

  List<CategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;

  CategoryProvider() {
    _listenToCategories();
  }

  // Listener en tiempo real desde Firestore
  void _listenToCategories() {
    _isLoading = true;
    notifyListeners();

    _firestore.collection('categories').orderBy('sortOrder').snapshots().listen((snapshot) {
      _categories = snapshot.docs.map((doc) => CategoryModel.fromDocument(doc)).toList();
      _isLoading = false;
      notifyListeners();
    }, onError: (error) {
      debugPrint('Error al escuchar categorias: $error');
      _isLoading = false;
      notifyListeners();
    });
  }

  // CR(U)D: Agregar
  Future<void> addCategory(CategoryModel category) async {
    try {
      await _firestore.collection('categories').add(category.toMap());
    } catch (e) {
      debugPrint('Error agregando categoria: $e');
      rethrow;
    }
  }

  // CR(U)D: Actualizar
  Future<void> updateCategory(CategoryModel category) async {
    try {
      await _firestore.collection('categories').doc(category.id).update(category.toMap());
    } catch (e) {
      debugPrint('Error actualizando categoria: $e');
      rethrow;
    }
  }

  // CR(U)D: Eliminar
  Future<void> deleteCategory(String id) async {
    try {
      await _firestore.collection('categories').doc(id).delete();
    } catch (e) {
      debugPrint('Error eliminando categoria: $e');
      rethrow;
    }
  }

  // Upload Imagen a Cloudinary (Reutilizando preset de productos)
  Future<String> uploadImage(Uint8List fileBytes, String fileName) async {
    try {
      final url = Uri.parse('https://api.cloudinary.com/v1_1/${AppConfig.cloudinaryCloudName}/image/upload');
      final request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = AppConfig.cloudinaryUploadPreset
        ..files.add(http.MultipartFile.fromBytes(
          'file',
          fileBytes,
          filename: fileName,
        ));

      final response = await request.send().timeout(const Duration(seconds: 15), onTimeout: () {
        throw Exception("Tiempo de espera agotado al subir la imagen.");
      });

      final responseData = await response.stream.bytesToString();
      if (response.statusCode == 200) {
        final jsonMap = json.decode(responseData);
        return jsonMap['secure_url'];
      } else {
        throw Exception("Error de Cloudinary API: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint('Error subiendo imagen de categoria: $e');
      rethrow;
    }
  }
}
