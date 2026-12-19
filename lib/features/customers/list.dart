import '../../shared_widgets/common.dart';
import 'customers.dart';

class Customers extends StatelessWidget {
  const Customers({super.key, this.picker = false, this.late = false});
  final bool picker, late;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CustomersCubit()..filter(late ? 1 : 0),
    child: Builder(
      builder: (c) {
        final filter = c.watch<CustomersCubit>();
        final accounts = c.data.accounts;
        final shown = filter.results(accounts);
        final l = c.l;
        final labels = [l.all, l.overdue, l.paid];
        return GradientScaffold(
          [
            header(
              picker ? l.choose : l.customers,
              leading: picker ? c.back() : null,
              action: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: ink,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.add),
                label: Text(l.customer),
                onPressed: () => c.run(() async {
                  final id = await editCustomer(c);
                  if (picker && id != null && c.mounted) c.pop(id);
                }),
              ),
            ),
            TextField(
              onChanged: filter.search,
              decoration: InputDecoration(
                hintText: l.search,
                prefixIcon: const Icon(Icons.search),
              ),
            ),
            SegmentedToggle(
              [
                for (int i = 0; i < 3; i++)
                  '${labels[i]} ${filter.results(accounts, i).length}',
              ],
              filter.state.filter,
              filter.filter,
            ),
          ],
          secondary: [
            if (shown.isEmpty) c.empty,
            for (final a in shown)
              c.row(a, tap: picker ? () => c.pop(a.person.id) : null),
          ],
        );
      },
    ),
  );
}
