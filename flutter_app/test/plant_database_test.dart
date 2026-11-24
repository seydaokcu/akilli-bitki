import 'package:akilli_bitki_app/database/plant_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PlantDatabase, backend sınıf adlarını esnek şekilde çözer', () {
    final aloe = PlantDatabase.getPlant('Aloe Vera');
    expect(aloe.latinName, 'Aloe vera');

    final calathea = PlantDatabase.getPlant('Calathea');
    expect(calathea.latinName, 'Calathea orbifolia');

    final monstera =
        PlantDatabase.getPlant('Monstera Deliciosa (Monstera deliciosa)');
    expect(monstera.latinName, 'Monstera deliciosa');
  });
}
