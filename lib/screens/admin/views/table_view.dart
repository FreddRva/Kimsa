import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kimsa/providers/table_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/data/models/table_model.dart';
import 'package:kimsa/core/app_colors.dart';

class TableView extends StatefulWidget {
  final bool isMobile;
  const TableView({super.key, required this.isMobile});

  @override
  State<TableView> createState() => _TableViewState();
}

class _TableViewState extends State<TableView> {
  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    
    final tableProvider = context.watch<TableProvider>();
    final tables = tableProvider.tables;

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
                          Text('Gestión de Mesas', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: textColor, letterSpacing: -0.5)),
                          Text('Monitorea y configura la distribución del salón', style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.5), fontWeight: FontWeight.w500)),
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
                      _headerLabel('NÚMERO', 2, textColor),
                      _headerLabel('CAPACIDAD', 2, textColor),
                      _headerLabel('ESTADO', 6, textColor),
                      const SizedBox(width: 100),
                    ],
                  ),
                ),

              if (!widget.isMobile) Divider(height: 1, color: borderColor),

              // Main List
              Expanded(
                child: tableProvider.isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.green))
                    : tables.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            padding: const EdgeInsets.all(24),
                            physics: const BouncingScrollPhysics(),
                            itemCount: tables.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              return _buildTableRow(tables[index], widget.isMobile, isDark, textColor, borderColor, cardColor);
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
    onPressed: () => _showTableDialog(null),
    icon: const Icon(Icons.add_rounded, size: 18),
    label: Text(isMobile ? 'Nuevo' : 'Nueva Mesa'),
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
        Icon(Icons.table_restaurant_outlined, size: 64, color: AppColors.grey.withOpacity(0.3)),
        const SizedBox(height: 24),
        const Text('No hay mesas configuradas',
            style: TextStyle(color: AppColors.grey, fontSize: 16, fontWeight: FontWeight.w600)),
      ],
    ),
  );

  Widget _buildTableRow(TableModel table, bool isMobile, bool isDark, Color textColor, Color borderColor, Color cardColor) {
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
            _buildTableIcon(isDark, textColor),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('MESA ${table.tableNumber}', style: TextStyle(color: textColor, fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 4),
                  _buildStatusIndicator(table, isDark),
                ],
              ),
            ),
            _buildRowAction(Icons.edit_outlined, AppColors.grey, () => _showTableDialog(table)),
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
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              alignment: Alignment.centerLeft,
              child: Text(table.tableNumber.padLeft(2, '0'), 
                style: TextStyle(fontWeight: FontWeight.w900, color: textColor.withOpacity(0.4), fontSize: 12, letterSpacing: 1)),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Icon(Icons.people_alt_rounded, size: 14, color: textColor.withOpacity(0.3)),
                const SizedBox(width: 8),
                Text('${table.capacity} PERS.', style: TextStyle(color: textColor.withOpacity(0.7), fontWeight: FontWeight.w700, fontSize: 13)),
              ],
            ),
          ),
          Expanded(flex: 6, child: _buildStatusIndicator(table, isDark)),
          SizedBox(
            width: 100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildRowAction(Icons.edit_outlined, AppColors.grey, () => _showTableDialog(table)),
                const SizedBox(width: 8),
                _buildRowAction(Icons.delete_outline_rounded, AppColors.red, () => _confirmDeleteTable(table)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableIcon(bool isDark, Color textColor) => Container(
    width: 48, height: 48,
    decoration: BoxDecoration(
      color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(Icons.table_restaurant_rounded, color: textColor.withOpacity(0.5), size: 20),
  );

  Widget _buildStatusIndicator(TableModel table, bool isDark) {
    final bool available = table.status == 'available';
    final color = available ? AppColors.green : AppColors.yellowOrange;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 8),
        Text(available ? 'DISPONIBLE' : 'OCUPADA', 
          style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1)),
      ],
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

  void _showTableDialog(TableModel? table) {
    final bool isMobile = MediaQuery.of(context).size.width < 1100;
    final numController =
        TextEditingController(text: table?.tableNumber.toString() ?? '');
    final capController =
        TextEditingController(text: table?.capacity.toString() ?? '4');
    String status = table?.status ?? 'available';

    showDialog(
      context: context,
      builder: (context) {
        final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
        final bgColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: bgColor,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(table == null ? 'Nueva Mesa' : 'Editar Mesa',
                style: TextStyle(fontWeight: FontWeight.w800, color: textColor)),
            content: SizedBox(
              width: isMobile ? MediaQuery.of(context).size.width * 0.8 : 350,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: numController,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      labelText: 'Número de Mesa',
                      labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                      hintText: 'Ej: 05, A1...',
                      hintStyle: TextStyle(color: textColor.withOpacity(0.5)),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: capController,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      labelText: 'Capacidad',
                      labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                      hintText: 'Número de personas',
                      hintStyle: TextStyle(color: textColor.withOpacity(0.5)),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: status,
                    dropdownColor: bgColor,
                    decoration: InputDecoration(
                      labelText: 'Estado Inicial',
                      labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: [
                      DropdownMenuItem(
                          value: 'available', child: Text('Disponible', style: TextStyle(color: textColor))),
                      DropdownMenuItem(value: 'occupied', child: Text('Ocupada', style: TextStyle(color: textColor))),
                    ],
                    onChanged: (v) => setDialogState(() => status = v!),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar',
                    style: TextStyle(color: AppColors.grey)),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (numController.text.isEmpty) return;

                  final newTable = TableModel(
                    id: table?.id ?? '',
                    tableNumber: numController.text,
                    capacity: int.tryParse(capController.text) ?? 4,
                    status: status,
                    currentOrderId: table?.currentOrderId,
                  );
                  try {
                    if (table == null) {
                      await context.read<TableProvider>().addTable(newTable);
                    } else {
                      await context.read<TableProvider>().updateTable(newTable);
                    }
                    if (mounted) Navigator.pop(context);
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('Error: $e'),
                            backgroundColor: AppColors.red),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.green,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Guardar Mesa',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      }
    );
  }

  void _confirmDeleteTable(TableModel table) {
    showDialog(
      context: context,
      builder: (context) {
        final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
        final bgColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;

        return AlertDialog(
          backgroundColor: bgColor,
          title: const Text('Eliminar Mesa', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.bold)),
          content: Text(
              '¿Estás seguro de que deseas eliminar la Mesa ${table.tableNumber}? Esta acción no se puede deshacer.',
              style: TextStyle(color: textColor)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar', style: TextStyle(color: AppColors.grey))),
            ElevatedButton(
              onPressed: () async {
                await context.read<TableProvider>().deleteTable(table.id);
                if (mounted) Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
              child:
                  const Text('Eliminar', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      }
    );
  }
}
