import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// Idioma do app em um campo de seleção.
///
/// Os nomes ficam no próprio idioma, para quem abriu o app em outro achar o
/// seu.
class LanguageSelect extends StatelessWidget {
  const LanguageSelect({
    super.key,
    required this.locale,
    required this.onChanged,
  });

  final Locale locale;
  final ValueChanged<Locale> onChanged;

  /// Uma entrada por idioma, com a chave do nome em `settings`.
  static const languages = <(Locale, String)>[
    (Locale('pt', 'BR'), 'languagePortuguese'),
    (Locale('en'), 'languageEnglish'),
    (Locale('es'), 'languageSpanish'),
    (Locale('ru'), 'languageRussian'),
    (Locale('uk'), 'languageUkrainian'),
    (Locale('fr'), 'languageFrench'),
    (Locale('ja'), 'languageJapanese'),
    (Locale('ko'), 'languageKorean'),
    (Locale('zh'), 'languageChinese'),
    (Locale('tr'), 'languageTurkish'),
    (Locale('ar'), 'languageArabic'),
    (Locale('hi'), 'languageHindi'),
    (Locale('it'), 'languageItalian'),
    (Locale('nl'), 'languageDutch'),
    (Locale('pl'), 'languagePolish'),
  ];

  @override
  Widget build(BuildContext context) {
    Locale? selected;
    for (final (option, _) in languages) {
      if (option.languageCode == locale.languageCode) selected = option;
    }
    return DropdownButtonFormField<Locale>(
      // O valor inicial só vale na criação: refaz o campo ao trocar.
      key: ValueKey('settings-language-$selected'),
      initialValue: selected,
      isExpanded: true,
      menuMaxHeight: 360,
      items: [
        for (final (option, name) in languages)
          DropdownMenuItem(
            value: option,
            child: Text('settings.$name'.tr(), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) {
        if (value != null && value != selected) onChanged(value);
      },
    );
  }
}
