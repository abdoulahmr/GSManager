import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/price_provider.dart';
import '../../models/price_log_model.dart';

class PriceLogsScreen extends ConsumerWidget {
  const PriceLogsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(priceProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: logs.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Text(
                  'لم يتم تسجيل أي أسعار حتى الآن. انقر على + لإضافة أسعار اليوم.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(8.0),
              itemCount: logs.length,
              separatorBuilder: (ctx, index) => const Divider(),
              itemBuilder: (context, index) {
                final log = logs[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _getKaratColor(log.karat),
                    child: Text(
                      '${log.karat}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(
                    'دج ${log.price.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(log.date),
                  trailing: const Icon(Icons.history),
                );
              },
            ),
    );
  }

  Color _getKaratColor(int karat) {
    switch (karat) {
      case 750:
        return Colors.amber;
      case 705:
        return Colors.orange;
      case 730:
        return Colors.deepPurple;
      default:
        return Colors.grey;
    }
  }

  void _showAddDialog(BuildContext context, WidgetRef ref) {
    final _formKey = GlobalKey<FormState>();
    final priceController = TextEditingController();
    final dateController = TextEditingController(text: DateTime.now().toIso8601String().split('T')[0]);
    
    int selectedKarat = 750;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('إضافة سجل أسعار'),
            content: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Date Picker
                  TextFormField(
                    controller: dateController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'التاريخ',
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    onTap: () async {
                      final pickedDate = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2023),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (pickedDate != null) {
                        setDialogState(() {
                          dateController.text = pickedDate.toIso8601String().split('T')[0];
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),

                  // Karat Dropdown
                  DropdownButtonFormField<int>(
                    value: selectedKarat,
                    decoration: const InputDecoration(labelText: 'الكارات'),
                    items: const [
                      DropdownMenuItem(value: 750, child: Text('750k ( الذهب الجديد)')),
                      DropdownMenuItem(value: 705, child: Text('705k ( الذهب الجديد)')),
                      DropdownMenuItem(value: 730, child: Text('730k ( الذهب المستخدم)')),
                    ],
                    onChanged: (value) {
                      setDialogState(() {
                        selectedKarat = value!;
                      });
                    },
                  ),
                  const SizedBox(height: 12),

                  // Price Input
                  TextFormField(
                    controller: priceController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'السعر لكل غرام (دج)',
                      prefixIcon: Icon(Icons.attach_money),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Price is required';
                      if (double.tryParse(v) == null) return 'رقم غير صالح';
                      return null;
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('الغاء'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    final newLog = PriceLogModel(
                      date: dateController.text,
                      karat: selectedKarat,
                      price: double.tryParse(priceController.text) ?? 0.0,
                    );

                    try {
                      await ref.read(priceProvider.notifier).addPriceLog(newLog);
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('تمت إضافة سجل الأسعار!')),
                        );
                      }
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text('خطأ في الحفظ: $e')),
                        );
                      }
                    }
                  }
                },
                child: const Text('حفظ'),
              ),
            ],
          );
        },
      ),
    );
  }
}