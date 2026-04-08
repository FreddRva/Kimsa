import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../data/models/product_model.dart';

import '../core/config/app_config.dart';

class ProductProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<ProductModel> _products = [];
  bool _isLoading = false;

  List<ProductModel> get products => _products;
  bool get isLoading => _isLoading;

  List<ProductModel> getProductsByCategory(String categoryId) {
    return _products.where((p) => p.categoryId == categoryId).toList();
  }

  ProductProvider() {
    _listenToProducts();
  }

  // Listener en tiempo real desde Firestore
  void _listenToProducts() {
    _isLoading = true;
    notifyListeners();

    _firestore.collection('products').snapshots().listen((snapshot) {
      final parsedProducts = snapshot.docs.map((doc) => ProductModel.fromDocument(doc)).toList();
      parsedProducts.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      _products = parsedProducts;
      _isLoading = false;
      notifyListeners();
    }, onError: (error) {
      debugPrint('Error al escuchar productos: \$error');
      _isLoading = false;
      notifyListeners();
    });
  }

  // CR(U)D: Agregar
  Future<void> addProduct(ProductModel product) async {
    try {
      await _firestore.collection('products').add(product.toMap()).timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('Error agregando producto: $e');
      rethrow;
    }
  }

  // CR(U)D: Actualizar
  Future<void> updateProduct(ProductModel product) async {
    try {
      await _firestore.collection('products').doc(product.id).update(product.toMap()).timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('Error actualizando producto: $e');
      rethrow;
    }
  }

  // CR(U)D: Eliminar
  Future<void> deleteProduct(String id) async {
    try {
      await _firestore.collection('products').doc(id).delete();
    } catch (e) {
      debugPrint('Error eliminando producto: \$e');
      rethrow;
    }
  }

  // Upload Imagen a Cloudinary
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
        throw Exception("Tiempo de espera agotado al subir la imagen. Verifica tu conexión a internet.");
      });

      final responseData = await response.stream.bytesToString();
      if (response.statusCode == 200) {
        final jsonMap = json.decode(responseData);
        return jsonMap['secure_url']; // URL pública directa desde Cloudinary
      } else {
        throw Exception("Error de Cloudinary API: ${response.statusCode} - $responseData");
      }
    } catch (e) {
      debugPrint('Error subiendo imagen a Cloudinary: $e');
      rethrow;
    }
  }
}
