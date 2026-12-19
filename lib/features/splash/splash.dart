import '../../shared_widgets/common.dart';

class Splash extends StatelessWidget {
  const Splash(this.start, this.biometric, {this.locked = false, super.key});
  final bool locked;
  final Future<void> Function() start, biometric;
  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final size = MediaQuery.sizeOf(context);
    final compact = size.height < 720;
    return GradientScaffold(
      [
        if (!compact && size.width < 680) const SizedBox(height: 20),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            l.app,
            textAlign: TextAlign.center,
            style: style(
              compact ? 60 : 76,
              weight: FontWeight.bold,
              display: true,
              color: cream,
            ),
          ),
        ),
        Text(
          l.tagline,
          style: heading.copyWith(color: Colors.white),
          textAlign: TextAlign.center,
        ),
        SizedBox(
          height: compact ? (size.height * .27).clamp(104.0, 190.0) : 270,
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 350,
              height: 270,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const CircleAvatar(radius: 109, backgroundColor: cream),
                  Transform.rotate(
                    angle: -.12,
                    child: Container(
                      width: 147,
                      height: 174,
                      decoration: BoxDecoration(
                        color: light,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: brown, width: 5),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.storefront_rounded,
                            size: 72,
                            color: brown,
                          ),
                          for (final w in [95.0, 74.0, 88.0])
                            Container(
                              height: 7,
                              width: w,
                              margin: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: pressed,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const Align(
                    alignment: Alignment(.56, .58),
                    child: CircleAvatar(
                      backgroundColor: brown,
                      radius: 38,
                      child: CircleAvatar(
                        backgroundColor: orange,
                        radius: 33,
                        child: Icon(
                          Icons.check_rounded,
                          color: light,
                          size: 48,
                        ),
                      ),
                    ),
                  ),
                  const Align(
                    alignment: Alignment(-.66, -.65),
                    child: Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 38,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
      secondary: [
        AsyncAction(l.start, start, icon: Icons.arrow_forward_rounded),
        AsyncAction(l.useBio, biometric, color: cream, icon: Icons.fingerprint),
        if (locked)
          Text(l.languages, textAlign: TextAlign.center)
        else
          TextButton(
            onPressed: () => context.run(
              () => context.ledger.change(
                context.ledger.repo.settings({
                  'language': l.localeName == 'km' ? 'en' : 'km',
                }),
              ),
            ),
            child: Text(l.languages, style: body),
          ),
      ],
      center: true,
    );
  }
}
