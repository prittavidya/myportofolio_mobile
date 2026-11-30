import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_detail_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/api_list_view.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

class ExperienceListScreen extends StatelessWidget {
  const ExperienceListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    String formatDate(DateTime date) =>
        localizations.formatMediumDate(date.toLocal());

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Experiences',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      body: ApiListView<Experience>(
        load: context.read<ApiClient>().getExperiences,
        emptyMessage: 'No experiences found.',
        errorPrefix: 'Gagal memuat pengalaman',
        itemBuilder: (context, experience) => Card(
          child: ListTile(
            leading: const Icon(Icons.work, color: Colors.deepPurple),
            title: Text(
              experience.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${experience.categoryLabel} · '
              '${formatDate(experience.startedAt)} – '
              '${experience.isOngoing ? 'Sekarang' : formatDate(experience.endedAt!)}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      ExperienceDetailScreen(experience: experience),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
