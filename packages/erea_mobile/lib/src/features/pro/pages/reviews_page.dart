import 'package:flutter/material.dart';

import '../../../domain.dart';
import '../../../ui.dart';

class ReviewsPage extends StatelessWidget {
  const ReviewsPage({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    'Mes avis',
    child: RemoteList(
      load: () => app(context).repository
          .rows('reviews', field: 'pro_id', value: app(context).repository.uid),
      item: (context, r) => Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${r['rating']} ★',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text('${r['comment']}'),
            Text(displayDate(r['created_at'])),
          ],
        ),
      ),
    ),
  );
}
