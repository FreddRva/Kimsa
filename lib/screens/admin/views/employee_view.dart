import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kimsa/providers/user_provider.dart';
import 'package:kimsa/providers/auth_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/data/models/user_model.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;

class EmployeeView extends StatefulWidget {
  final bool isMobile;
  const EmployeeView({super.key, required this.isMobile});

  @override
  State<EmployeeView> createState() => _EmployeeViewState();
}

class _EmployeeViewState extends State<EmployeeView> {
  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    
    final userProvider = context.watch<UserProvider>();
    final users = userProvider.users;

    return Container(
      margin: EdgeInsets.all(widget.isMobile ? 16 : 32),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 30, offset: const Offset(0, 15))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Enhanced Header
              Padding(
                padding: const EdgeInsets.all(32),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Gestión del Equipo', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: textColor, letterSpacing: -0.5)),
                          Text('Administra accesos y roles de tus colaboradores', style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.5), fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    _buildAddButton(widget.isMobile),
                  ],
                ),
              ),

              Divider(height: 1, color: borderColor),

              // Desktop Header
              if (!widget.isMobile)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.02),
                  child: Row(
                    children: [
                      _headerLabel('NOMBRE', 3, textColor),
                      _headerLabel('CORREO ELECTRÓNICO', 3, textColor),
                      _headerLabel('ROL / CARGO', 2, textColor),
                      const SizedBox(width: 100),
                    ],
                  ),
                ),

              if (!widget.isMobile) Divider(height: 1, color: borderColor),

              // Main List
              Expanded(
                child: userProvider.isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.green))
                    : users.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            padding: const EdgeInsets.all(24),
                            physics: const BouncingScrollPhysics(),
                            itemCount: users.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              return _buildEmployeeRow(users[index], widget.isMobile, isDark, textColor, borderColor, cardColor);
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerLabel(String label, int flex, Color textColor) => Expanded(
    flex: flex,
    child: Text(label, style: TextStyle(color: textColor.withOpacity(0.3), fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1.5))
  );

  Widget _buildAddButton(bool isMobile) => ElevatedButton.icon(
    onPressed: () => _showUserDialog(null),
    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
    label: Text(isMobile ? 'Nuevo' : 'Nuevo Empleado'),
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.green,
      foregroundColor: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 0,
      shadowColor: AppColors.green.withOpacity(0.4),
    ),
  );

  Widget _buildEmptyState() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.people_outline, size: 64, color: AppColors.grey.withOpacity(0.3)),
        const SizedBox(height: 24),
        const Text('No hay empleados registrados',
            style: TextStyle(color: AppColors.grey, fontSize: 16, fontWeight: FontWeight.w600)),
      ],
    ),
  );

  Widget _buildEmployeeRow(UserModel user, bool isMobile, bool isDark, Color textColor, Color borderColor, Color cardColor) {
    if (isMobile) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.02),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            _buildEmployeeAvatar(user),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.name, style: TextStyle(color: textColor, fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 4),
                  _buildRoleChip(user.role),
                ],
              ),
            ),
            _buildRowAction(Icons.edit_outlined, AppColors.grey, () => _showUserDialog(user)),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.01),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                _buildEmployeeAvatar(user),
                const SizedBox(width: 16),
                Text(user.name, style: TextStyle(color: textColor, fontWeight: FontWeight.w700, fontSize: 14)),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(user.email, style: TextStyle(color: textColor.withOpacity(0.5), fontWeight: FontWeight.w500, fontSize: 13)),
          ),
          Expanded(flex: 2, child: _buildRoleChip(user.role)),
          SizedBox(
            width: 100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildRowAction(Icons.edit_outlined, AppColors.grey, () => _showUserDialog(user)),
                const SizedBox(width: 8),
                _buildRowAction(Icons.delete_outline_rounded, AppColors.red, () => _confirmDeleteUser(user)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeAvatar(UserModel user) {
    final color = _getRoleColor(user.role);
    return Container(
      width: 44, height: 44,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
        border: Border.all(color: color.withOpacity(0.2), width: 2),
      ),
      child: Center(
        child: Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
            style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 16)),
      ),
    );
  }

  Widget _buildRoleChip(String role) {
    final color = _getRoleColor(role);
    return UnconstrainedBox(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Text(role.toUpperCase(), 
          style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 9, letterSpacing: 1)),
      ),
    );
  }

  Widget _buildRowAction(IconData icon, Color color, VoidCallback onTap) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    ),
  );

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin':
        return AppColors.red;
      case 'waiter':
        return AppColors.green;
      case 'kitchen':
        return AppColors.yellowOrangeDark;
      case 'cashier':
        return Colors.blue;
      default:
        return AppColors.grey;
    }
  }

  void _showUserDialog(UserModel? user) {
    final isEditing = user != null;
    final nameCtrl = TextEditingController(text: isEditing ? user.name : '');
    final emailCtrl = TextEditingController(text: isEditing ? user.email : '');
    final passCtrl = TextEditingController(); // Nuevo campo de contraseña
    String selectedRole = isEditing ? user.role : 'waiter';
    bool isLoading = false;
    bool obscurePassword = true;

    final bool isMobile = MediaQuery.of(context).size.width < 1100;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
        final bgColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: bgColor,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(isEditing ? 'Editar Empleado' : 'Nuevo Empleado',
                style: TextStyle(fontWeight: FontWeight.w800, color: textColor)),
            content: SizedBox(
              width: isMobile ? MediaQuery.of(context).size.width * 0.8 : 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  if (!isEditing)
                    TextField(
                        controller: passCtrl,
                        obscureText: obscurePassword,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                            labelText: 'Contraseña Inicial',
                            labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20, color: textColor),
                              onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                            ),
                            hintText: 'Mínimo 6 caracteres',
                            hintStyle: TextStyle(color: textColor.withOpacity(0.5)))),
                  const SizedBox(height: 16),
                  TextField(
                      controller: nameCtrl,
                      style: TextStyle(color: textColor),
                      decoration: InputDecoration(
                          labelText: 'Nombre Completo',
                          labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                          border: const OutlineInputBorder())),
                  const SizedBox(height: 16),
                  TextField(
                      controller: emailCtrl,
                      enabled: !isEditing,
                      style: TextStyle(color: textColor),
                      decoration: InputDecoration(
                          labelText: 'Correo Electrónico',
                          labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                          filled: isEditing,
                          fillColor: isEditing ? (isDark ? Colors.white12 : Colors.black12) : null,
                          border: const OutlineInputBorder())),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedRole,
                    dropdownColor: bgColor,
                    decoration: InputDecoration(
                        labelText: 'Rol en el Restaurante',
                        labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                        border: const OutlineInputBorder()),
                    items: [
                      DropdownMenuItem(
                          value: 'waiter', child: Text('Mozo / Waiter', style: TextStyle(color: textColor))),
                      DropdownMenuItem(
                          value: 'cashier', child: Text('Cajero / Cashier', style: TextStyle(color: textColor))),
                      DropdownMenuItem(
                          value: 'admin', child: Text('Administrador / Admin', style: TextStyle(color: textColor))),
                    ],
                    onChanged: (v) => setDialogState(() => selectedRole = v!),
                  ),
                  ],
                ),
              ),
            ),
            actions: [
              if (!isLoading)
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar',
                        style: TextStyle(color: AppColors.grey))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.headerDark,
                    foregroundColor: Colors.white),
                onPressed: isLoading
                    ? null
                    : () async {
                        if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty) return;
                        if (!isEditing && passCtrl.text.length < 6) {
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('La contraseña debe tener al menos 6 caracteres')));
                          return;
                        }

                        setDialogState(() => isLoading = true);
                        
                        try {
                          final authProv = context.read<AuthProvider>();
                          final userProv = context.read<UserProvider>();

                          if (isEditing) {
                            final updatedUser = UserModel(
                              uid: user.uid,
                              email: emailCtrl.text.trim(),
                              role: selectedRole,
                              name: nameCtrl.text.trim()
                            );
                            await userProv.updateUser(updatedUser);
                          } else {
                            try {
                              final credential = await authProv.createSecondaryUser(
                                emailCtrl.text.trim(), 
                                passCtrl.text.trim()
                              );

                              final newUser = UserModel(
                                uid: credential.user!.uid,
                                email: emailCtrl.text.trim(),
                                role: selectedRole,
                                name: nameCtrl.text.trim()
                              );
                              await userProv.addUser(newUser);
                            } on FirebaseAuthException catch (e) {
                              if (e.code == 'email-already-in-use') {
                                // Intentar reactivar si existe en BD
                                final reactivated = await userProv.reactivateUserByEmail(
                                  emailCtrl.text.trim(),
                                  nameCtrl.text.trim(),
                                  selectedRole,
                                );
                                if (reactivated) {
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                                      content: Text('Cuenta reactivada exitosamente. Se usará su contraseña anterior.'),
                                      backgroundColor: AppColors.green,
                                    ));
                                    Navigator.pop(ctx);
                                  }
                                  return; // Salir de la función con éxito
                                } else {
                                  throw Exception('El correo ya existe pero no se encontró en la base de datos de usuarios para reactivar.');
                                }
                              } else {
                                rethrow;
                              }
                            }
                          }
                          
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (e) {
                          setDialogState(() => isLoading = false);
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                                content: Text('Error: $e'),
                                backgroundColor: AppColors.red));
                          }
                        }
                      },
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text(isEditing ? 'Actualizar' : 'Registrar'),
              )
            ],
          ),
        );
      }
    );
  }

  void _confirmDeleteUser(UserModel user) {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
        final bgColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;

        return AlertDialog(
          backgroundColor: bgColor,
          title: const Text('Eliminar del Equipo', style: TextStyle(color: AppColors.red)),
          content: Text(
              '¿Seguro que deseas eliminar a "${user.name}"? Se eliminará su acceso (Authentication) y su perfil/rol en Kimsa.',
              style: TextStyle(color: textColor)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar',
                    style: TextStyle(color: AppColors.grey))),
            ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    foregroundColor: Colors.white),
                onPressed: () async {
                  Navigator.pop(ctx);
                  try {
                    await context.read<UserProvider>().deleteUser(user.uid);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Usuario eliminado correctamente')),
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error eliminando usuario: $e'), backgroundColor: AppColors.red),
                    );
                  }
                },
                child: const Text('Eliminar Acceso'))
          ],
        );
      });
  }
}
