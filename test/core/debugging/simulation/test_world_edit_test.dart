import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:ournego/core/debugging/simulation/test_world/test_image_server.dart';
import 'package:ournego/core/debugging/simulation/test_world/test_world.dart';
import 'package:ournego/features/business/domain/entities/app_schedule.dart';
import 'package:ournego/features/map/domain/entities/business_type.dart';

void main() {
  group('TestWorld owner edits', () {
    test('every listing starts with three pictures', () {
      final w = TestWorld();
      for (final b in w.businesses) {
        expect(w.owned(b.id).images, hasLength(3));
        expect(w.toBusiness(b).images, hasLength(3));
      }
    });

    test('text fields, category, phone and hours are edited in memory', () {
      final w = TestWorld();
      const id = 'debug-biz-1';
      w.editName(id, 'Nuevo nombre');
      w.editDescription(id, 'Otra descripción');
      w.editLocation(id, 'Av. Nueva 1', 19.7, -103.4);
      w.editCategory(id, BusinessType.shop.index);
      w.editPhone(id, '3411234567');
      w.editHours(id, const [
        AppSchedule(dayOfWeek: 0, openMinutes: 480, closeMinutes: 900),
      ]);
      final owned = w.owned(id);
      expect(owned.name, 'Nuevo nombre');
      expect(owned.description, 'Otra descripción');
      expect(owned.address, 'Av. Nueva 1');
      expect(owned.latitude, 19.7);
      expect(owned.category, BusinessType.shop.index);
      expect(owned.phoneNumber, '3411234567');
      expect(owned.hours.single.closeMinutes, 900);
      expect(w.toBusiness(w.byId(id)!).name, 'Nuevo nombre');
      w.editPhone(id, null);
      expect(w.owned(id).phoneNumber, isNull);
    });

    test(
      'uploads add a picture, deletes remove it, reorder sets the order',
      () {
        final w = TestWorld();
        const id = 'debug-biz-2';
        w.addImage(id, Uint8List.fromList([1, 2, 3]));
        var urls = w.owned(id).images;
        expect(urls, hasLength(4));
        final uploaded = urls.last;

        w.reorderImages(id, [uploaded, ...urls.take(3)]);
        expect(w.owned(id).images.first, uploaded);

        w.deleteImage(id, uploaded);
        urls = w.owned(id).images;
        expect(urls, hasLength(3));
        expect(urls, isNot(contains(uploaded)));

        // An incomplete order is ignored.
        final before = List.of(urls);
        w.reorderImages(id, urls.take(2).toList());
        expect(w.owned(id).images, before);
      },
    );

    test('edits notify listeners and reset restores the listing', () {
      final w = TestWorld();
      var calls = 0;
      w.addListener(() => calls++);
      w.editName('debug-biz-1', 'X');
      expect(calls, 1);
      w.reset();
      expect(w.byId('debug-biz-1')!.name, 'Panadería La Nueva');
    });
  });

  group('TestImageServer', () {
    testWidgets('serves generated and uploaded pictures over loopback', (
      tester,
    ) async {
      final overrides = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = overrides);
      await tester.runAsync(() async {
        final server = TestImageServer();
        await server.start();
        addTearDown(server.stop);
        server.put('mine', Uint8List.fromList([9, 8, 7]));

        Future<List<int>> get(String id) async {
          final client = HttpClient();
          final request = await client.getUrl(Uri.parse(server.urlFor(id)));
          final response = await request.close();
          final bytes = await response.fold<List<int>>(
            [],
            (all, chunk) => all..addAll(chunk),
          );
          client.close();
          return bytes;
        }

        expect(await get('mine'), [9, 8, 7]);
        final generated = await get('debug-biz-1-seed-0');
        // PNG signature.
        expect(generated.take(4), [0x89, 0x50, 0x4E, 0x47]);
        expect(await get('debug-biz-1-seed-0'), generated);
        expect(await get('debug-biz-1-seed-1'), isNot(generated));
        expect(server.idOf(server.urlFor('mine')), 'mine');
        expect(server.idOf('https://example.com/'), isNull);
      });
    });
  });
}
