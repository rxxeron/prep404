import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/institution_repository.dart';

void main() {
  group('Location models parse v2 Postgres /api/v2/catalog/locations payloads', () {
    test('DivisionModel.fromJson handles v2 string-normalized maps and legacy rows', () {
      final v2Div = DivisionModel.fromJson({'id': 'Dhaka', 'name': 'Dhaka'});
      expect(v2Div.id, 'Dhaka');
      expect(v2Div.nameEn, 'Dhaka');

      final legacyDiv = DivisionModel.fromJson({
        'id': 3,
        'name_en': 'Rajshahi',
        'name_bn': 'রাজশাহী',
        'code': 'RAJ',
      });
      expect(legacyDiv.id, '3');
      expect(legacyDiv.nameEn, 'Rajshahi');
      expect(legacyDiv.nameBn, 'রাজশাহী');
      expect(legacyDiv.code, 'RAJ');
    });

    test('DistrictModel.fromJson handles unfiltered v2 maps, filtered strings, and legacy rows', () {
      final unfilteredV2 = DistrictModel.fromJson({
        'name': 'Faridpur',
        'division': 'Dhaka',
      });
      expect(unfilteredV2.id, 'Faridpur');
      expect(unfilteredV2.nameEn, 'Faridpur');
      expect(unfilteredV2.divisionId, 'Dhaka');

      final filteredV2 = DistrictModel.fromJson({
        'id': 'Gazipur',
        'name': 'Gazipur',
        'name_en': 'Gazipur',
        'division_id': 'Dhaka',
      });
      expect(filteredV2.id, 'Gazipur');
      expect(filteredV2.nameEn, 'Gazipur');
      expect(filteredV2.divisionId, 'Dhaka');
    });
  });
}
