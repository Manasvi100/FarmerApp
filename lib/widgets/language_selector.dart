import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/localization_service.dart';
import '../l10n/app_localizations.dart';

class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final localizationService = Provider.of<LocalizationService>(context);
    final appLocalizations = AppLocalizations.of(context)!;

    return PopupMenuButton<String>(
      icon: const Icon(Icons.language, color: Colors.white),
      tooltip: appLocalizations.language,
      onSelected: (String languageCode) {
        localizationService.setLanguage(languageCode);
      },
      itemBuilder: (BuildContext context) => [
        PopupMenuItem<String>(
          value: 'en',
          child: Text(appLocalizations.english),
        ),
        PopupMenuItem<String>(
          value: 'hi',
          child: Text(appLocalizations.hindi),
        ),
        PopupMenuItem<String>(
          value: 'es',
          child: Text(appLocalizations.spanish),
        ),
      ],
    );
  }
}
