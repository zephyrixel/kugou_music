import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/models/pagination.dart';
import 'package:kgmusic/core/widgets/paged_list_controller.dart';

void main() {
  test('empty pages terminate even when the server total is too large', () {
    expect(
      canLoadNextPage(
        loadedItemCount: 1,
        lastPageItemCount: 0,
        pageSize: 30,
        total: 1000,
      ),
      isFalse,
    );
  });

  test(
    'cache emission keeps the request busy until network completes',
    () async {
      final network = Completer<void>();
      final cached = Completer<void>();
      var calls = 0;
      final controller = PagedListController<String>(
        pageSize: 1,
        itemId: (s) => s,
        fetchPage: (page, size, refresh) async* {
          calls++;
          yield PageSnapshot(
            items: ['cached'],
            page: page,
            pageSize: size,
            total: 3,
          );
          cached.complete();
          await network.future;
          yield PageSnapshot(
            items: ['fresh'],
            page: page,
            pageSize: size,
            total: 3,
          );
        },
      );
      final load = controller.reset();
      await cached.future;
      await controller.loadMore();
      expect(calls, 1);
      expect(controller.loadingMore, isTrue);
      network.complete();
      await load;
      expect(controller.items, ['fresh']);
      controller.dispose();
    },
  );

  test(
    'clear invalidates a pending search without fetching an empty keyword',
    () async {
      final response = Completer<PageSnapshot<String>>();
      final controller = PagedListController<String>(
        itemId: (s) => s,
        fetchPage: (_, _, _) => response.future.asStream(),
      );
      final load = controller.reset();
      controller.clear();
      response.complete(
        const PageSnapshot(items: ['old'], page: 1, pageSize: 30),
      );
      await load;
      expect(controller.items, isEmpty);
      expect(controller.initialLoading, isFalse);
      controller.dispose();
    },
  );

  test(
    'reset and dispose cancel silent streams and finish both loads',
    () async {
      final feeds = <StreamController<PageSnapshot<String>>>[];
      var cancellations = 0;
      final pager = PagedListController<String>(
        itemId: (item) => item,
        fetchPage: (_, _, _) {
          final stream = StreamController<PageSnapshot<String>>(
            onCancel: () {
              cancellations++;
            },
          );
          feeds.add(stream);
          return stream.stream;
        },
      );
      final old = pager.reset();
      final next = pager.reset();
      expect(cancellations, 1);
      pager.dispose();
      expect(cancellations, 2);
      await Future.wait([old, next]).timeout(const Duration(seconds: 1));
      for (final feed in feeds) {
        await feed.close();
      }
    },
  );

  test('duplicate remote pages stop pagination', () async {
    final controller = PagedListController<String>(
      pageSize: 1,
      itemId: (s) => s,
      fetchPage: (page, size, _) => Stream.value(
        PageSnapshot(items: ['a'], page: page, pageSize: size, total: 100),
      ),
    );
    await controller.reset();
    await controller.loadMore();
    expect(controller.hasMore, isFalse);
    controller.dispose();
  });

  group('canLoadNextPage', () {
    test('uses the server total when it is available', () {
      expect(
        canLoadNextPage(
          loadedItemCount: 50,
          lastPageItemCount: 50,
          pageSize: 50,
          total: 51,
        ),
        isTrue,
      );
      expect(
        canLoadNextPage(
          loadedItemCount: 51,
          lastPageItemCount: 1,
          pageSize: 50,
          total: 51,
        ),
        isFalse,
      );
    });

    test('falls back to a full-page check when total is absent', () {
      expect(
        canLoadNextPage(
          loadedItemCount: 50,
          lastPageItemCount: 50,
          pageSize: 50,
        ),
        isTrue,
      );
      expect(
        canLoadNextPage(
          loadedItemCount: 63,
          lastPageItemCount: 13,
          pageSize: 50,
        ),
        isFalse,
      );
    });
  });

  group('PagedListController', () {
    test('merges pages and de-duplicates by id', () async {
      final pages = <int, List<String>>{
        1: ['a', 'b', 'c'],
        2: ['c', 'd'],
      };
      final controller = PagedListController<String>(
        pageSize: 3,
        itemId: (item) => item,
        fetchPage: (page, pageSize, forceRefresh) async* {
          yield PageSnapshot(
            items: pages[page] ?? const [],
            page: page,
            pageSize: pageSize,
            total: 4,
          );
        },
      );

      await controller.loadMore(reset: true);
      expect(controller.items, ['a', 'b', 'c']);
      expect(controller.hasMore, isTrue);
      expect(controller.initialLoading, isFalse);

      await controller.loadMore();
      expect(controller.items, ['a', 'b', 'c', 'd']);
      expect(controller.hasMore, isFalse);
      expect(controller.total, 4);

      controller.dispose();
    });

    test(
      'a cached terminal page does not block retry of its failed refresh',
      () async {
        final requests = <(int, bool)>[];
        final controller = PagedListController<int>(
          pageSize: 1,
          itemId: (item) => item.toString(),
          fetchPage: (page, size, forceRefresh) async* {
            requests.add((page, forceRefresh));
            yield PageSnapshot(
              items: [page],
              page: page,
              pageSize: size,
              total: 2,
            );
            if (page == 2 && !forceRefresh) throw StateError('Offline');
          },
        );
        addTearDown(controller.dispose);
        await controller.reset();
        await controller.loadMore();
        expect(controller.items, [1, 2]);
        expect(controller.hasMore, isFalse);
        expect(controller.loadMoreError, isA<StateError>());

        await controller.retry();

        expect(requests, [(1, false), (2, false), (2, true)]);
        expect(controller.items, [1, 2]);
        expect(controller.loadMoreError, isNull);
      },
    );

    test('reset invalidates in-flight pages', () async {
      final gate = Completer<void>();
      var page1Calls = 0;
      final controller = PagedListController<String>(
        pageSize: 2,
        itemId: (item) => item,
        fetchPage: (page, pageSize, forceRefresh) async* {
          if (page == 1) {
            page1Calls += 1;
            if (page1Calls == 1) {
              await gate.future;
              yield const PageSnapshot(
                items: ['stale'],
                page: 1,
                pageSize: 2,
                total: 1,
              );
              return;
            }
          }
          yield PageSnapshot(
            items: const ['fresh'],
            page: page,
            pageSize: pageSize,
            total: 1,
          );
        },
      );

      final first = controller.loadMore(reset: true);
      await Future<void>.delayed(Duration.zero);
      final second = controller.loadMore(reset: true);
      gate.complete();
      await first;
      await second;

      expect(controller.items, ['fresh']);
      expect(page1Calls, 2);

      controller.dispose();
    });

    test('surfaces load-more errors without wiping items', () async {
      var calls = 0;
      final controller = PagedListController<String>(
        pageSize: 1,
        itemId: (item) => item,
        fetchPage: (page, pageSize, forceRefresh) async* {
          calls += 1;
          if (calls == 1) {
            yield PageSnapshot(
              items: const ['a'],
              page: page,
              pageSize: pageSize,
              total: 2,
            );
            return;
          }
          throw StateError('network');
        },
      );

      await controller.loadMore(reset: true);
      expect(controller.items, ['a']);

      await controller.loadMore();
      expect(controller.items, ['a']);
      expect(controller.loadMoreError, isA<StateError>());
      expect(controller.loadingMore, isFalse);

      controller.dispose();
    });

    test('keepItems 刷新期间保留旧列表，成功后收敛到第一页', () async {
      final pages = <int, List<String>>{
        1: ['a', 'b'],
        2: ['c', 'd'],
      };
      var page1Loads = 0;
      final controller = PagedListController<String>(
        pageSize: 2,
        itemId: (item) => item,
        fetchPage: (page, pageSize, forceRefresh) async* {
          if (page == 1) page1Loads += 1;
          yield PageSnapshot(
            items: pages[page] ?? const [],
            page: page,
            pageSize: pageSize,
            total: 4,
          );
        },
      );

      await controller.loadMore(reset: true);
      await controller.loadMore();
      expect(controller.items, ['a', 'b', 'c', 'd']);

      // Pull-to-refresh re-anchors on page 1; later pages reload on scroll.
      await controller.reset(forceRefresh: true, keepItems: true);
      expect(page1Loads, 2);
      expect(controller.items, ['a', 'b']);
      expect(controller.hasMore, isTrue);
      expect(controller.initialLoading, isFalse);

      await controller.loadMore();
      expect(controller.items, ['a', 'b', 'c', 'd']);

      controller.dispose();
    });
  });
}
