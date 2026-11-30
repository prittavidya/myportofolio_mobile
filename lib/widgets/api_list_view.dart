import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

// Daftar data dari API yang menangani kondisi loading, error (dengan tombol
// Retry), kosong, dan pull-to-refresh. Dipakai bersama oleh halaman daftar
// Achievement dan Experience agar logika FutureBuilder tidak diduplikasi.
class ApiListView<T> extends StatefulWidget {
  const ApiListView({
    required this.load,
    required this.itemBuilder,
    required this.emptyMessage,
    required this.errorPrefix,
    super.key,
  });

  // Dipanggil sekali di initState dan setiap kali pengguna memuat ulang.
  final Future<List<T>> Function() load;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyMessage;
  final String errorPrefix;

  @override
  State<ApiListView<T>> createState() => _ApiListViewState<T>();
}

class _ApiListViewState<T> extends State<ApiListView<T>> {
  late Future<List<T>> _future;

  @override
  void initState() {
    super.initState();
    // Future dibuat sekali di initState, bukan di build(), agar request HTTP
    // tidak dikirim ulang setiap kali widget di-rebuild.
    _future = widget.load();
  }

  Future<void> _reload() async {
    final future = widget.load();
    setState(() {
      _future = future;
    });
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<T>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(
                    '${widget.errorPrefix}: ${describeApiError(snapshot.error)}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final items = snapshot.data ?? <T>[];

        if (items.isEmpty) {
          // AlwaysScrollableScrollPhysics agar pull-to-refresh tetap bisa
          // dipakai walaupun daftar kosong.
          return RefreshIndicator(
            onRefresh: _reload,
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: constraints.maxHeight,
                  child: Center(child: Text(widget.emptyMessage)),
                ),
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (context, index) =>
                widget.itemBuilder(context, items[index]),
          ),
        );
      },
    );
  }
}
