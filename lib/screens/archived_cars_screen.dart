import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/models.dart';

/// Cars taken out of the main list. Their records are kept and they can be restored.
class ArchivedCarsScreen extends StatelessWidget {
  const ArchivedCarsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Archived cars')),
      body: ValueListenableBuilder(
        valueListenable: Hive.box<Car>('cars').listenable(),
        builder: (context, Box<Car> box, _) {
          final cars = box.values.where((c) => c.archived).toList();
          if (cars.isEmpty) {
            return const Center(child: Text('No archived cars.'));
          }
          return ListView.separated(
            itemCount: cars.length,
            separatorBuilder: (_, __) => const Divider(height: 0),
            itemBuilder: (context, i) {
              final car = cars[i];
              return ListTile(
                title: Text(car.name),
                subtitle: Text('${car.type} · ${car.numberPlate}'),
                trailing: TextButton(
                  onPressed: () {
                    car.archived = false;
                    car.save();
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('${car.name} is back in your list')));
                  },
                  child: const Text('Restore'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
