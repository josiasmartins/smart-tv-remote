import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'presentation/remote/remote_page.dart';

class RemoteApp extends StatelessWidget {
  const RemoteApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Controle Samsung',
        theme: AppTheme.dark,
        home: const RemotePage(),
      );
}