// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String get commonDelete => 'Supprimer';

  @override
  String get commonRename => 'Renommer';

  @override
  String get commonShare => 'Partager';

  @override
  String get commonArchive => 'Archiver';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonDismiss => 'Ignorer';

  @override
  String get commonOk => 'OK';

  @override
  String get commonClose => 'Fermer';

  @override
  String get commonUndo => 'Annuler';

  @override
  String get commonError => 'Erreur';

  @override
  String get prefsDebugToolsShown => 'Outils de débogage affichés en bas';

  @override
  String get prefsDebugToolsHidden => 'Outils de débogage masqués';

  @override
  String get prefsSectionAppearance => 'Apparence';

  @override
  String get prefsSectionReminders => 'Rappels';

  @override
  String get prefsSectionStorage => 'Stockage';

  @override
  String get prefsSectionDailyFiles => 'Fichiers du jour';

  @override
  String get prefsSectionHeaders => 'En-têtes';

  @override
  String get prefsSectionContent => 'Contenu';

  @override
  String get prefsSectionWidgetHealth => 'État du widget';

  @override
  String get prefsSectionAbout => 'À propos';

  @override
  String get prefsWidgetDarkTheme => 'Thème sombre du widget';

  @override
  String get prefsWidgetDarkThemeSubtitle =>
      'Utiliser le thème sombre pour le widget';

  @override
  String get prefsWidgetTransparency => 'Transparence du widget';

  @override
  String prefsWidgetOpacity(int percent) {
    return 'Opaque à $percent %';
  }

  @override
  String prefsPercent(int percent) {
    return '$percent %';
  }

  @override
  String get prefsWidgetTextSize => 'Taille du texte du widget';

  @override
  String get prefsDailyTemplateTitle => 'Modèle du fichier du jour';

  @override
  String get prefsDailyTemplateNone => 'Aucun modèle défini';

  @override
  String get prefsDailyTemplateSet => 'Modèle configuré';

  @override
  String get prefsDailyTemplateDescription =>
      'Définissez le modèle utilisé pour créer les nouveaux fichiers du jour. Vous pouvez utiliser la syntaxe Markdown.';

  @override
  String get prefsDailyFileNameTitle => 'Nom du fichier du jour';

  @override
  String get prefsDailyFileNameDescription =>
      'Nommez le fichier de chaque jour. Utilisez YYYY pour l’année, MM pour le mois et DD pour le jour ; le reste est gardé tel quel. Un / range le jour dans des dossiers, par exemple YYYY/MM/DD.';

  @override
  String get prefsDailyFileNameLabel => 'Modèle de nom';

  @override
  String prefsDailyFileNameToday(String fileName) {
    return 'Aujourd’hui : $fileName';
  }

  @override
  String get prefsDailyFileNameNote =>
      'Les jours qui ont déjà un fichier le gardent : seuls les jours écrits à partir de maintenant prennent le nouveau nom.';

  @override
  String get prefsVersion => 'Version';

  @override
  String get prefsVersionUnknown => 'Inconnue';

  @override
  String get prefsAboutTitle => 'À propos de PlaneTxt';

  @override
  String get prefsAboutSubtitle =>
      'Un logiciel pérenne, aux choix affirmés, pour gérer votre vie en texte brut';

  @override
  String get prefsAboutDescription =>
      'Un logiciel pérenne, aux choix affirmés, écrit avec Flutter pour gérer votre vie en texte brut : tâches, agenda, journal et notes.';

  @override
  String get prefsAboutApproach =>
      'Grâce à une approche plus structurée mais souple, avec des fichiers Markdown quotidiens au lieu d’un calendar.txt et d’un todo.txt, PlaneTxt offre une expérience plus efficace, plus évolutive et plus agréable.';

  @override
  String get themeModeTitle => 'Mode du thème';

  @override
  String get themeModeSystem => 'Système';

  @override
  String get themeModeLight => 'Clair';

  @override
  String get themeModeDark => 'Sombre';

  @override
  String get themeModeDialogTitle => 'Choisir le thème';

  @override
  String get themeModeSystemDescription => 'Suivre le réglage du système';

  @override
  String get themeModeLightDescription => 'Toujours utiliser le thème clair';

  @override
  String get themeModeDarkDescription => 'Toujours utiliser le thème sombre';

  @override
  String themeModeFromFile(String mode) {
    return '$mode, décidé par un fichier';
  }

  @override
  String get themeFileTitle => 'Fichier du thème';

  @override
  String get themeFileUnset => 'Aucun fichier';

  @override
  String get themeRuleDialogTitle => 'Sombre ou clair depuis un fichier';

  @override
  String get themeRuleExplanation =>
      'Un ordinateur de ce type ne peut pas savoir que le bureau est passé au sombre. Donnez le fichier que votre propre script écrit, dites quel thème une correspondance amène, et donnez le motif que la première ligne du fichier doit suivre. Sans fichier à ce nom, ou sans motif correct, le fichier ne dit rien et le choix du dessus continue de répondre.';

  @override
  String themeFileReads(String path) {
    return 'Lecture : $path';
  }

  @override
  String get themeFileClear => 'Ne pas utiliser de fichier';

  @override
  String get themeFileWaitsPattern =>
      'Le fichier ne décide de rien tant qu’un motif n’est pas défini';

  @override
  String themeFileWaitsFile(String path) {
    return 'Rien à lire : aucun fichier vers « $path »';
  }

  @override
  String get themeTriggerTitle => 'Déclencheur du thème';

  @override
  String get themeTriggerDark => 'Sombre';

  @override
  String get themeTriggerDarkDescription =>
      'Une première ligne qui correspond rend le thème sombre, tout le reste le rend clair';

  @override
  String get themeTriggerLight => 'Clair';

  @override
  String get themeTriggerLightDescription =>
      'Une première ligne qui correspond rend le thème clair, tout le reste le rend sombre';

  @override
  String get themeRegexTitle => 'Motif du thème';

  @override
  String get themeRegexDialogTitle => 'Motif que la première ligne doit suivre';

  @override
  String get themeRegexExplanation =>
      'Une expression régulière essayée sur la première ligne du fichier, les espaces et le retour à la ligne qu’un script y laisse retirés, et la casse gardée — écrivez (?i) au début quand la casse ne doit pas compter. Tant qu’un motif correct n’est pas écrit ici, le fichier ne décide de rien.';

  @override
  String get themeRegexNotSound =>
      'Ce n’est pas une expression régulière valide';

  @override
  String get themeRegexWouldDark =>
      'En ce moment, ce motif rend l’application sombre';

  @override
  String get themeRegexWouldLight =>
      'En ce moment, ce motif rend l’application claire';

  @override
  String get themeColorTitle => 'Thème de couleurs';

  @override
  String get themeColorDialogTitle => 'Choisir le thème de couleurs';

  @override
  String get themeDescriptionGruvbox => 'Palette de couleurs rétro groove';

  @override
  String get themeDescriptionNord =>
      'Palette arctique aux tons bleutés du Nord';

  @override
  String get themeDescriptionAdwaita => 'Thème par défaut de GNOME';

  @override
  String get themeDescriptionMonokai => 'Palette Monokai classique';

  @override
  String get themeDescriptionEverforest =>
      'Palette de couleurs confortable et agréable';

  @override
  String get themeDescriptionSolarized =>
      '« Des couleurs précises pour les machines et les gens » : la palette publiée, dans ses deux thèmes';

  @override
  String get headersTodoTitle => 'Motif de l’en-tête des tâches';

  @override
  String get headersTodoDescription =>
      'Définissez l’expression régulière qui reconnaît l’en-tête sous lequel insérer les tâches.';

  @override
  String get headersTodoExample =>
      'Reconnaît « # Todos », « # ✅ Todos », « # Tasks », etc.';

  @override
  String get headersEventTitle => 'Motif de l’en-tête des événements';

  @override
  String get headersEventDescription =>
      'Définissez l’expression régulière qui reconnaît l’en-tête sous lequel insérer les événements.';

  @override
  String get headersEventExample =>
      'Reconnaît « # Events », « # 📅 Events », « # Événements du jour », etc.';

  @override
  String get headersLogTitle => 'Motif de l’en-tête du journal';

  @override
  String get headersLogDescription =>
      'Définissez l’expression régulière qui reconnaît l’en-tête sous lequel insérer les entrées du journal.';

  @override
  String get headersLogExample =>
      'Reconnaît « # Logs », « # 📝 Logs », « # Journal », etc.';

  @override
  String get headersNotesTitle => 'Motif de l’en-tête des notes';

  @override
  String get headersNotesDescription =>
      'Définissez l’expression régulière qui reconnaît le chapitre où les notes du jour sont gardées.';

  @override
  String get headersNotesExample =>
      'Reconnaît « # Notes », « # 🗒️ Notes », « # Idées », etc.';

  @override
  String get headersNoPattern => 'Aucun motif défini';

  @override
  String headersPattern(String regex) {
    return 'Motif : $regex';
  }

  @override
  String get headersExamplePatterns => 'Exemples de motifs :';

  @override
  String get headersRegexLabel => 'Expression régulière';

  @override
  String get headersRegexHelper =>
      'Syntaxe des expressions régulières. ^ correspond au début de la ligne.';

  @override
  String get headersSaved => 'Motif enregistré';

  @override
  String headersInvalid(String error) {
    return 'Expression régulière invalide : $error';
  }

  @override
  String chapterAtLine(String chapter, int line) {
    return '$chapter · ligne $line';
  }

  @override
  String chapterNoHeader(String chapter) {
    return '$chapter · sans en-tête';
  }

  @override
  String get chaptersFix => 'Corriger les en-têtes';

  @override
  String chaptersFixed(String chapters) {
    return 'Des en-têtes ont été ajoutés au jour : $chapters';
  }

  @override
  String get shapeSound =>
      'Ces réglages se tiennent : un jour qui a perdu l’un des quatre chapitres en retrouve l’en-tête.';

  @override
  String shapeVerdictAbsent(String chapter) {
    return '$chapter : le modèle ne contient aucun en-tête que l’expression trouve ; un jour qui l’a perdu ne peut pas en recevoir un.';
  }

  @override
  String shapeVerdictWrongLevel(String chapter, int line, String header) {
    return '$chapter : la ligne $line du modèle, $header, est un chapitre sous un autre chapitre ; ce n’est pas là qu’un jour tient ses chapitres.';
  }

  @override
  String shapeVerdictShared(
      String chapter, int line, String header, String other) {
    return '$chapter : la ligne $line du modèle, $header, répond d’abord à $other ; elle serait écrite pour ce chapitre-là et laisserait l’autre sans en-tête.';
  }

  @override
  String shapeVerdictAmbiguous(String chapter, int line, String header) {
    return '$chapter : deux chapitres du modèle répondent à cette expression ; seule la ligne $line, $header, est écrite.';
  }

  @override
  String shapeVerdictBroken(String chapter) {
    return '$chapter : cette expression n’en est pas une ; rien ne compte comme ce chapitre et rien ne peut y être écrit.';
  }

  @override
  String get contentNotesInChapterTitle =>
      'Limiter les notes non marquées au chapitre Notes';

  @override
  String get contentNotesInChapterSubtitle =>
      'Une ligne sans & n’est une note que sous le chapitre Notes et ses sous-chapitres. Ailleurs, c’est du texte, que le jour ne montre que dans l’éditeur.';

  @override
  String get remindersTitle => 'Rappels des événements';

  @override
  String get remindersOff => 'Désactivés';

  @override
  String get remindersAtStart => 'Au début de l’événement';

  @override
  String get remindersOneHourBefore => '1 heure avant';

  @override
  String remindersMinutesBefore(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes avant',
      one: '1 minute avant',
    );
    return '$_temp0';
  }

  @override
  String get allDayRemindersTitle => 'Événements toute la journée';

  @override
  String get allDayRemindersNone => 'Aucun';

  @override
  String allDayRemindersEveryDay(String time) {
    return 'Chaque jour à $time';
  }

  @override
  String get storageLocationTitle => 'Dossier de stockage';

  @override
  String get storageDefaultDisplay => 'Par défaut (Documents de l’app/Org)';

  @override
  String get storageResetTooltip => 'Rétablir le dossier par défaut';

  @override
  String get storageChooseTitle => 'Choisir le dossier de stockage';

  @override
  String get storageChoosePrompt =>
      'Choisissez où enregistrer vos fichiers PlaneTxt :';

  @override
  String get storageChooseHintAndroid =>
      'Choisissez un dossier synchronisé par Syncthing, Dropbox, etc. pour accéder à vos fichiers depuis d’autres appareils. Aucune autorisation particulière n’est requise.';

  @override
  String get storageChooseHintOther =>
      'Choisissez n’importe quel dossier pour partager vos fichiers avec d’autres outils.';

  @override
  String get storageDefaultTitle => 'Dossier par défaut';

  @override
  String get storageDefaultDescriptionAndroid =>
      'Réservé à PlaneTxt : les applications de synchronisation ne le voient pas, et désinstaller l’application le supprime';

  @override
  String get storageDefaultDescriptionOther =>
      'Le dossier Org de vos Documents';

  @override
  String get storageCustomTitle => 'Dossier personnalisé';

  @override
  String get storageCustomSubtitle =>
      'Choisir un dossier (synchronisé, par exemple)';

  @override
  String storageCannotWrite(String path, String error) {
    return 'Impossible d’écrire dans $path : $error\nLe dossier de stockage n’a pas changé.';
  }

  @override
  String storageChanged(String location) {
    return 'Nouveau dossier de stockage : $location';
  }

  @override
  String storagePickError(String error) {
    return 'Erreur lors du choix du dossier : $error';
  }

  @override
  String get storageResetTitle => 'Rétablir le dossier de stockage';

  @override
  String get storageResetConfirm =>
      'Voulez-vous vraiment revenir au dossier de stockage par défaut ?';

  @override
  String get storageResetButton => 'Rétablir';

  @override
  String get storageResetDone => 'Dossier de stockage par défaut rétabli';

  @override
  String get storageDailiesTitle => 'Dossier des jours personnalisé';

  @override
  String storageDailiesSubtitleDefault(String folder) {
    return 'Par défaut : dossier $folder du dossier de stockage';
  }

  @override
  String get storageDailiesHint =>
      'Dossier des fichiers du jour, relatif au dossier de stockage. Il peut se trouver dans le dossier des notes : vos jours apparaîtront alors aussi comme notes.';

  @override
  String get storageDailiesFieldLabel => 'Dossier relatif';

  @override
  String get storageDailiesExample => 'notes/Dailies';

  @override
  String storageDailiesHelper(String folder) {
    return 'Laisser vide pour utiliser le dossier $folder par défaut';
  }

  @override
  String storageDailiesInvalid(String path) {
    return '« $path » n’est pas un dossier à l’intérieur du dossier de stockage';
  }

  @override
  String storageDailiesChanged(String folder) {
    return 'Dossier des jours changé en : $folder';
  }

  @override
  String storageDailiesResetDone(String folder) {
    return 'Les jours sont de nouveau dans le dossier $folder par défaut';
  }

  @override
  String get storageDailiesDefaultButton => 'Utiliser le dossier par défaut';

  @override
  String get storageBacklogTitle => 'Fichier « En attente »';

  @override
  String storageBacklogSubtitleDefault(String path) {
    return 'Avec les jours : $path';
  }

  @override
  String get storageBacklogHint =>
      'Le fichier où attendent les lignes sans jour, relatif au dossier de stockage. D’autres programmes y écrivent aussi.';

  @override
  String get storageBacklogFieldLabel => 'Fichier relatif';

  @override
  String get storageBacklogExample => 'Inbox.md';

  @override
  String storageBacklogHelper(String path) {
    return 'Laisser vide pour la garder avec les jours, dans $path';
  }

  @override
  String storageBacklogUnwatched(String path) {
    return '$path est hors du dossier des jours, celui que l’application surveille : une ligne qu’un autre programme y écrit n’est vue que lorsque l’application regarde de nouveau, pas tout de suite.';
  }

  @override
  String storageBacklogInvalid(String path) {
    return '« $path » n’est pas un fichier du dossier de stockage';
  }

  @override
  String get storageBacklogUnwritten =>
      'La config du dossier n’a pas pu être écrite, les lignes sans jour restent donc où elles étaient';

  @override
  String storageBacklogChanged(String path) {
    return 'Les lignes sans jour attendent désormais dans : $path';
  }

  @override
  String storageBacklogResetDone(String path) {
    return 'Les lignes sans jour sont retournées auprès des jours, dans $path';
  }

  @override
  String get storageBacklogDefaultButton => 'Utiliser le dossier des jours';

  @override
  String get notesSearchHint =>
      'Rechercher, ou saisir un nom et appuyer sur Entrée';

  @override
  String get notesAddButton => 'Ajouter une note';

  @override
  String get notesEmpty => 'Aucune note pour l’instant';

  @override
  String get notesNoneFound => 'Aucune note trouvée';

  @override
  String get notesEmptyHint =>
      'Touchez le bouton + pour créer votre première note';

  @override
  String get notesNoneFoundHint => 'Essayez un autre terme de recherche';

  @override
  String notesPromptCreate(String path) {
    return 'Créer $path';
  }

  @override
  String notesPromptOpen(String name) {
    return 'Ouvrir $name';
  }

  @override
  String notesPromptCreated(String path) {
    return 'Créée : $path';
  }

  @override
  String notesPromptNotEmpty(String name) {
    return '« $name » contient quelque chose, elle reste';
  }

  @override
  String notesCopiedToClipboard(String name) {
    return 'Note « $name » copiée dans le presse-papiers';
  }

  @override
  String notesShareFailed(String error) {
    return 'Impossible de partager : $error';
  }

  @override
  String notesMovedTo(String name, String path) {
    return 'Note « $name » déplacée vers $path';
  }

  @override
  String notesRestoreFailed(String error) {
    return 'Impossible de restaurer : $error';
  }

  @override
  String notesArchiveFailed(String error) {
    return 'Impossible d’archiver : $error';
  }

  @override
  String get notesDeleteTitle => 'Supprimer la note';

  @override
  String notesDeleteConfirm(String name) {
    return 'Voulez-vous vraiment supprimer la note « $name » ?';
  }

  @override
  String notesDeleteFailed(String error) {
    return 'Suppression impossible : $error';
  }

  @override
  String notesUnreadable(String name) {
    return 'La note « $name » n’a pas pu être lue (est-ce bien du texte UTF-8 ?). Elle n’a pas été modifiée.';
  }

  @override
  String get notesPlainReadonly =>
      'Un fichier texte du dossier Notes : l’application le lit et le recherche, sans jamais le modifier.';

  @override
  String notesNoLongerExists(String name) {
    return 'La note « $name » n’existe plus';
  }

  @override
  String get notesAddTitle => 'Nouvelle note';

  @override
  String get notesNameLabel => 'Nom de la note';

  @override
  String get notesNameHint => 'Saisissez le nom de la note';

  @override
  String get notesFolderLabel => 'Dossier (facultatif)';

  @override
  String get notesFolderHint => 'p. ex. Travail, Personnel';

  @override
  String get notesCreate => 'Créer';

  @override
  String get notesAlreadyExists => 'Une note porte déjà ce nom';

  @override
  String notesCreateFailed(String error) {
    return 'Impossible de créer la note : $error';
  }

  @override
  String get notesRenameTitle => 'Renommer la note';

  @override
  String notesRenamed(String name) {
    return 'Note renommée en « $name »';
  }

  @override
  String get notesRenameFailed =>
      'Impossible de renommer la note. Un fichier porte peut-être déjà ce nom.';

  @override
  String get notesRenameFileHint =>
      'Son nom sur le disque, extension comprise : l’application renomme le fichier, elle n’y écrit jamais.';

  @override
  String get notesRenameNeedsOwnExtension =>
      'Un fichier texte en lecture seule garde une extension à lui : il ne peut pas devenir une note ici.';

  @override
  String notesRenamedOffList(String name) {
    return '« $name » est renommé : aucun motif des Paramètres du dossier ne demande ce nom, le fichier reste sur le disque et quitte cette liste.';
  }

  @override
  String get noteItemEmpty => 'Note vide';

  @override
  String get editorNoteHint =>
      'Écrivez votre note ici…\n\nVous pouvez utiliser la syntaxe Markdown :\n# En-tête\n**gras** *italique*\n- liste à puces\n1. liste numérotée\n- [ ] tâche';

  @override
  String get editorNoteSaved => 'Note enregistrée';

  @override
  String editorDailyTitle(String date) {
    return 'Notes du jour - $date';
  }

  @override
  String get editorDailyHint =>
      'Écrivez vos notes du jour ici…\n\nVous pouvez utiliser la syntaxe Markdown :\n# En-tête\n- @09:30 événement\n- [ ] tâche\n**gras** *italique*\n- liste à puces\n1. liste numérotée';

  @override
  String get editorDailySaved => 'Notes du jour enregistrées';

  @override
  String editorAutosaveFailed(String error) {
    return 'Échec de l’enregistrement automatique : $error';
  }

  @override
  String editorSaveFailed(String error) {
    return 'Échec de l’enregistrement : $error';
  }

  @override
  String editorSaveCopyFailed(String error) {
    return 'Impossible d’enregistrer votre version : $error';
  }

  @override
  String get editorBold => 'Gras';

  @override
  String get editorItalic => 'Italique';

  @override
  String get editorHeader => 'En-tête';

  @override
  String get editorBulletList => 'Liste à puces';

  @override
  String get editorNumberedList => 'Liste numérotée';

  @override
  String get editorToggleTodo => 'Cocher ou décocher la tâche';

  @override
  String get editorTodoItem => 'Tâche';

  @override
  String get editorInsertTime => 'Insérer une heure';

  @override
  String get editorCode => 'Code';

  @override
  String get editorContentSaved => 'Contenu enregistré';

  @override
  String get editorSelectTime => 'Choisissez l’heure :';

  @override
  String editorTimePreview(String inserted) {
    return 'Aperçu : $inserted';
  }

  @override
  String get editorInsert => 'Insérer';

  @override
  String get editorConflictTitle => 'Fichier modifié hors de PlaneTxt';

  @override
  String get editorConflictDeleted =>
      'Une autre application ou un outil de synchronisation a supprimé ce fichier pendant que vous l’éditiez.';

  @override
  String get editorConflictChanged =>
      'Une autre application ou un outil de synchronisation a modifié ce fichier pendant que vous l’éditiez.';

  @override
  String get editorConflictKeepBothHint =>
      '« Garder les deux » enregistre votre version dans une note à part.';

  @override
  String get editorConflictDiscardMine => 'Abandonner la mienne';

  @override
  String get editorConflictLoadTheirs => 'Charger l’autre';

  @override
  String get editorConflictKeepBoth => 'Garder les deux';

  @override
  String get editorConflictRecreateWithMine => 'Recréer avec la mienne';

  @override
  String get editorConflictKeepMine => 'Garder la mienne';

  @override
  String get searchHint => 'Rechercher dans les jours, l’attente et les notes';

  @override
  String get searchPrompt => 'Tapez pour rechercher';

  @override
  String get searchNoResults => 'Aucun résultat';

  @override
  String markdownOpenFailed(String link) {
    return 'Impossible d’ouvrir $link';
  }

  @override
  String get conflictTitle => 'Conflits de synchronisation';

  @override
  String get conflictNoneLeft => 'Plus aucune version en conflit.';

  @override
  String conflictHeader(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count fichiers ont changé à deux endroits à la fois. Ouvrez-en un pour comparer les deux versions et garder ce qu’il vous faut.',
      one:
          'Un fichier a changé à deux endroits à la fois. Ouvrez-le pour comparer les deux versions et garder ce qu’il vous faut.',
    );
    return '$_temp0';
  }

  @override
  String conflictUnreadable(String error) {
    return 'Cette copie ne peut pas être lue : $error';
  }

  @override
  String get conflictCurrentGone =>
      'Le fichier dont vient cette copie n’existe plus. Gardez la copie pour le remettre en place, ou supprimez-la.';

  @override
  String get conflictSameText =>
      'Les deux versions contiennent le même texte : la copie peut être supprimée.';

  @override
  String get conflictDiffLegend =>
      'Les lignes présentes seulement dans la copie sont marquées +, celles présentes seulement dans le fichier actuel sont marquées -.';

  @override
  String get conflictCurrentFile => 'Fichier actuel';

  @override
  String get conflictCopy => 'Copie';

  @override
  String get conflictKeepBoth => 'Garder les deux';

  @override
  String get conflictDropCopy => 'Supprimer la copie';

  @override
  String get conflictKeepCurrent => 'Garder le fichier actuel';

  @override
  String get conflictKeepCopy => 'Garder la copie';

  @override
  String get conflictCopyDeleted => 'Copie supprimée';

  @override
  String conflictCopyKeptAs(String path) {
    return 'Copie gardée sous $path';
  }

  @override
  String conflictCannotResolve(String error) {
    return 'Le conflit ne peut pas être résolu : $error';
  }

  @override
  String get mainNavCalendar => 'Calendrier';

  @override
  String get mainNavNotes => 'Notes';

  @override
  String get mainNavSettings => 'Paramètres';

  @override
  String get mainStorageChoiceTitle => 'Où garder vos fichiers ?';

  @override
  String get mainStorageChoiceBody =>
      'PlaneTxt garde vos jours et vos notes sous forme de simples fichiers Markdown.\n\nChoisissez un dossier partagé par une application de synchronisation (Syncthing, Dropbox…) pour y accéder depuis vos autres appareils. Par défaut, ils restent privés à PlaneTxt : les applications de synchronisation ne les voient pas, et désinstaller l’application les supprime.\n\nVous pourrez changer cela plus tard dans les Paramètres.';

  @override
  String get mainKeepDefault => 'Garder le dossier par défaut';

  @override
  String get mainChooseFolder => 'Choisir un dossier';

  @override
  String get mainStorageLost =>
      'Votre dossier de stockage est inaccessible (supprimé, déplacé ou accès révoqué). Tant que vous ne l’aurez pas sélectionné à nouveau, les modifications sont enregistrées dans le dossier privé de l’application et ne seront pas synchronisées.';

  @override
  String get mainLater => 'Plus tard';

  @override
  String get mainSelectFolder => 'Sélectionner le dossier';

  @override
  String mainConflictCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers ont deux versions en conflit.',
      one: 'Un fichier a deux versions en conflit.',
    );
    return '$_temp0';
  }

  @override
  String get mainResolve => 'Résoudre';

  @override
  String get mainBuildingCache => 'Construction du cache…';

  @override
  String mainBuildingCacheProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Construction du cache… $done/$total fichiers',
      one: 'Construction du cache… $done/$total fichier',
    );
    return '$_temp0';
  }

  @override
  String get calendarToday => 'Aujourd’hui';

  @override
  String get calendarSearchTooltip => 'Rechercher dans les jours et les notes';

  @override
  String get calendarQuickAddTooltip =>
      'Ajout rapide d’un événement ou d’une tâche';

  @override
  String get calendarEditTooltip => 'Modifier le jour';

  @override
  String get calendarMoreTooltip => 'Plus';

  @override
  String get calendarCarryOverMenu => 'Reporter les tâches non faites';

  @override
  String get calendarWeekReviewMenu => 'Revue de la semaine';

  @override
  String calendarUndoneOn(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tâches non faites le $day',
      one: '$count tâche non faite le $day',
    );
    return '$_temp0';
  }

  @override
  String get calendarCarryOver => 'Reporter';

  @override
  String get calendarNothingToday => 'Rien de prévu aujourd’hui pour l’instant';

  @override
  String get calendarNothingThisDay => 'Rien pour ce jour';

  @override
  String get calendarStartDay => 'Commencer la journée';

  @override
  String get calendarWriteDay => 'Écrire ce jour';

  @override
  String get calendarQuickAdd => 'Ajout rapide';

  @override
  String calendarSaveFailed(String error) {
    return 'Impossible d’enregistrer : $error';
  }

  @override
  String get calendarReadFailed =>
      'Le fichier de ce jour n’a pas pu être lu (est-ce bien du texte UTF-8 ?). Il n’a pas été modifié.';

  @override
  String get calendarNoUndoneTodos =>
      'Aucune tâche non faite les jours précédents';

  @override
  String calendarTodosMoved(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tâches déplacées au $date',
      one: '$count tâche déplacée au $date',
    );
    return '$_temp0';
  }

  @override
  String calendarTodosCopied(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tâches copiées au $date',
      one: '$count tâche copiée au $date',
    );
    return '$_temp0';
  }

  @override
  String calendarTodosHidden(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tâches copiées au $date et masquées dans leur jour',
      one: '$count tâche copiée au $date et masquée dans son jour',
    );
    return '$_temp0';
  }

  @override
  String get quickAddTitle => 'Ajout rapide';

  @override
  String quickAddAddingTo(String date) {
    return 'Ajout au $date';
  }

  @override
  String get quickAddEvent => 'Événement';

  @override
  String get quickAddAllDay => 'Toute la journée';

  @override
  String get quickAddLogWithHour => 'Avec l’heure où c’est arrivé';

  @override
  String get quickAddTodo => 'Tâche';

  @override
  String get quickAddLog => 'Journal';

  @override
  String get quickAddNote => 'Note';

  @override
  String get quickAddTitleHint => 'Saisissez un titre…';

  @override
  String get quickAddAddEvent => 'Ajouter l’événement';

  @override
  String get quickAddAddTodo => 'Ajouter la tâche';

  @override
  String get quickAddAddLog => 'Ajouter au journal';

  @override
  String get quickAddSaveNote => 'Enregistrer la note';

  @override
  String get quickAddTitleRequired => 'Saisissez un titre';

  @override
  String get quickAddEventAdded => 'Événement ajouté';

  @override
  String get quickAddTodoAdded => 'Tâche ajoutée';

  @override
  String get quickAddLogAdded => 'Ajouté au journal';

  @override
  String get quickAddNoteSaved => 'Note enregistrée';

  @override
  String get refillTitle => 'Reporter les tâches non faites';

  @override
  String get refillMove => 'Déplacer';

  @override
  String get refillCopy => 'Copier';

  @override
  String get refillMoveHelp =>
      'Elles quittent leur jour et apparaissent sur le jour sélectionné.';

  @override
  String get refillCopyHelp =>
      'Elles restent dans leur jour et apparaissent aussi sur le jour sélectionné.';

  @override
  String get refillSelectAll => 'Tout sélectionner';

  @override
  String get refillSelectNone => 'Tout désélectionner';

  @override
  String get refillMoveHere => 'Déplacer ici';

  @override
  String get refillCopyHere => 'Copier ici';

  @override
  String get refillCopyAndHide => 'Copier et masquer';

  @override
  String get refillCopyAndHideHelp =>
      'Elles apparaissent sur le jour sélectionné et sont mises de côté dans leur jour, qui les garde à lire sans les montrer.';

  @override
  String get refillCopyAndHideHere => 'Copier et masquer ici';

  @override
  String get weekStartTitle => 'Début de la semaine';

  @override
  String weekStartByLanguage(String day) {
    return '$day, selon la langue';
  }

  @override
  String get weekStartDialogTitle => 'Début de la semaine';

  @override
  String get weekStartExplanation =>
      'La grille du mois, la revue de la semaine et les choix de date commencent la semaine à ce jour.';

  @override
  String get weekStartLanguageChoice => 'Selon la langue';

  @override
  String get weekStartLanguageDescription =>
      'Le français commence la semaine au lundi, l’anglais américain au dimanche. Le calendrier suit la langue de l’application.';

  @override
  String get weekReviewTitle => 'Revue de la semaine';

  @override
  String get weekReviewPreviousWeek => 'Semaine précédente';

  @override
  String get weekReviewNextWeek => 'Semaine suivante';

  @override
  String weekReviewRange(String start, String end) {
    return 'Du $start au $end';
  }

  @override
  String weekReviewSummary(int doneCount, int openCount, int eventCount) {
    String _temp0 = intl.Intl.pluralLogic(
      doneCount,
      locale: localeName,
      other: '$doneCount tâches faites',
      one: '$doneCount tâche faite',
    );
    String _temp1 = intl.Intl.pluralLogic(
      eventCount,
      locale: localeName,
      other: '$eventCount événements',
      one: '$eventCount événement',
    );
    return '$_temp0, $openCount encore à faire, $_temp1';
  }

  @override
  String get weekReviewCarriedOver => 'Reportées';

  @override
  String weekReviewOnDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'sur $count jours',
      one: 'sur $count jour',
    );
    return '$_temp0';
  }

  @override
  String get weekReviewStillOpen => 'Encore à faire';

  @override
  String get weekReviewDone => 'Faites';

  @override
  String get weekReviewEvents => 'Événements';

  @override
  String get dayEvents => 'Événements';

  @override
  String get dayTasks => 'Tâches';

  @override
  String get dayLogs => 'Journal';

  @override
  String get dayNotes => 'Notes';

  @override
  String get dayEditInFile => 'Modifier dans le fichier';

  @override
  String get todoHide => 'Masquer';

  @override
  String get todoPostpone => 'Reporter';

  @override
  String get todoMenuDone => 'Une tâche que le jour a finie reste où elle est.';

  @override
  String get todoPostponeHelp => 'Quel jour doit la prendre ?';

  @override
  String get todoHidden => 'Tâche mise de côté dans son jour';

  @override
  String todoPostponed(String date) {
    return 'Reportée au $date';
  }

  @override
  String todoStillInDay(String date) {
    return 'Reportée au $date, mais son jour n’a pas été écrit et la montre encore';
  }

  @override
  String get todoNoLongerThere => 'Cette tâche n’est plus dans le jour';

  @override
  String get errorInitFailed =>
      'Impossible d’initialiser l’application. Redémarrez-la.';

  @override
  String get errorFileOperation =>
      'L’opération sur le fichier a échoué. Vérifiez les autorisations de stockage.';

  @override
  String get errorDirectory =>
      'Impossible d’accéder au dossier. Vérifiez les autorisations de stockage.';

  @override
  String get errorPermissionDenied =>
      'Autorisation refusée. Accordez les autorisations nécessaires.';

  @override
  String get errorParse =>
      'Impossible de lire le contenu. Le format du fichier est peut-être invalide.';

  @override
  String get errorValidation =>
      'Saisie invalide. Vérifiez vos données et réessayez.';

  @override
  String get errorNetwork =>
      'Erreur réseau. Vérifiez votre connexion Internet.';

  @override
  String get errorWidget => 'L’opération sur le widget a échoué. Réessayez.';

  @override
  String get errorNotification =>
      'Impossible d’envoyer la notification. Vérifiez les paramètres de notification.';

  @override
  String get errorGeneric => 'Une erreur s’est produite. Réessayez.';

  @override
  String get errorScreenTitle => 'Oups ! Une erreur s’est produite';

  @override
  String get errorUnexpected =>
      'Une erreur inattendue s’est produite. Redémarrez l’application.';

  @override
  String get errorTemplateEmpty => 'Le modèle ne peut pas être vide.';

  @override
  String get errorTemplatePathSeparator =>
      'Le modèle ne peut pas contenir le caractère antislash \\.';

  @override
  String get errorTemplateFolderName =>
      'Chaque dossier entre les / du modèle doit porter un nom simple.';

  @override
  String get errorTemplateIllegalCharacters =>
      'Le modèle ne peut pas contenir les caractères : * ? \" < > |.';

  @override
  String get errorTemplateLeadingDot =>
      'Le modèle ne peut pas commencer par un point.';

  @override
  String errorTemplateMissing(String placeholder) {
    return 'Le modèle doit contenir $placeholder.';
  }

  @override
  String errorTemplateRepeated(String placeholder) {
    return 'Le modèle ne doit contenir $placeholder qu’une seule fois.';
  }

  @override
  String shareSaveError(String error) {
    return 'Impossible d’enregistrer : $error';
  }

  @override
  String get icsFileEmpty => 'Le fichier est vide ou illisible';

  @override
  String icsReadError(String error) {
    return 'Erreur de lecture du fichier : $error';
  }

  @override
  String get icsNotACalendar =>
      'Ce n’est pas un fichier d’agenda (.ics) : rien n’a été importé';

  @override
  String get icsNoEvents => 'Aucun événement dans le fichier d’agenda';

  @override
  String icsProcessError(String error) {
    return 'Erreur de traitement de l’agenda : $error';
  }

  @override
  String get icsAddTitle => 'Ajouter des événements';

  @override
  String icsFoundEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count événements à ajouter :',
      one: '$count événement à ajouter :',
    );
    return '$_temp0';
  }

  @override
  String get icsAddButton => 'Ajouter';

  @override
  String get icsAlreadyThere => 'Ces événements sont déjà dans PlaneTxt';

  @override
  String icsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count événements ajoutés',
      one: '$count événement ajouté',
    );
    return '$_temp0';
  }

  @override
  String icsAddedSomeSkipped(int added, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added événements ajoutés',
      one: '$added événement ajouté',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped déjà présents',
      one: '$skipped déjà présent',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String icsAddError(String error) {
    return 'Erreur lors de l’ajout des événements : $error';
  }

  @override
  String get notificationChannelName => 'Rappels d’événements';

  @override
  String get notificationChannelDescription =>
      'Notifications des événements à venir dans PlaneTxt';

  @override
  String get notificationOpenAction => 'Ouvrir la notification';

  @override
  String get homeWidgetNoContentToday => 'Aucun contenu pour aujourd’hui';

  @override
  String get homeWidgetEvents => 'Événements';

  @override
  String get homeWidgetTasks => 'Tâches';

  @override
  String get homeWidgetNoEventsOrTasks =>
      'Aucun événement ni tâche pour aujourd’hui';

  @override
  String get homeWidgetNoRecentNotes => 'Aucune note récente';

  @override
  String get mainNavBacklog => 'En attente';

  @override
  String backlogIdeaCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count idées à traiter',
      one: '1 idée à traiter',
      zero: 'Aucune idée à traiter',
    );
    return '$_temp0';
  }

  @override
  String get backlogIdeaCountTooltip =>
      'Ce que compte le point rouge : les lignes que personne n’a encore transformées en quoi que ce soit';

  @override
  String get backlogSectionTodos => 'Tâches sans jour';

  @override
  String get backlogAddButton => 'Écrire une idée';

  @override
  String get backlogAddTitle => 'Quelque chose sans jour';

  @override
  String get backlogAddHint => 'Écrivez-le';

  @override
  String get backlogAddEmpty => 'Rien n’a été écrit';

  @override
  String get backlogAddDone => 'Écrite comme une idée';

  @override
  String get backlogEditFile => 'Modifier le fichier';

  @override
  String get backlogFileHint =>
      'Un fichier Markdown simple, où un autre programme peut aussi écrire';

  @override
  String get backlogEmpty => 'Rien à traiter';

  @override
  String get backlogEmptyHint =>
      'Toute ligne qui n’est ni un titre ni une tâche est une idée, et paraît ici : une ligne écrite ci-dessous, ou qu’un autre programme envoie dans le fichier.';

  @override
  String get backlogNoStorage =>
      'Aucun dossier de stockage pour accueillir des lignes';

  @override
  String get backlogUnreadable => 'La lecture des lignes a échoué';

  @override
  String get backlogRefused =>
      'Le fichier a changé ailleurs : rien n’a été écrit, et il est montré tel qu’il est.';

  @override
  String get backlogMarkTodo => 'En faire une tâche';

  @override
  String get backlogMarkedByAnother =>
      'Un autre programme a marqué cette ligne : note, journal ou rendez-vous';

  @override
  String get backlogLineMenu => 'Ce qu’on peut faire de cette ligne';

  @override
  String bodyMoreLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes écrites dessous',
      one: '1 ligne écrite dessous',
    );
    return '$_temp0';
  }

  @override
  String get backlogFindLine => 'La retrouver dans le fichier';

  @override
  String get backlogDelete => 'L’enlever';

  @override
  String backlogDeleted(String text) {
    return 'Ligne enlevée du fichier : $text';
  }

  @override
  String get backlogSchedule => 'Lui donner un jour';

  @override
  String get backlogScheduleDone => 'Elle est déjà cochée';

  @override
  String get backlogScheduleNothing =>
      'Cette ligne ne dit rien qu’un jour puisse accueillir';

  @override
  String backlogScheduled(String date) {
    return 'Envoyée au $date';
  }

  @override
  String backlogScheduledInBoth(String date) {
    return 'Envoyée au $date, mais les lignes n’ont pas été écrites et la montrent encore';
  }

  @override
  String backlogWriteFailed(String error) {
    return 'Les lignes n’ont pas pu être écrites : $error';
  }

  @override
  String get backlogEditorHint =>
      'Une idée par ligne. Un titre est de la structure, « - [ ] » est une tâche sans jour, et tout le reste est une idée.';

  @override
  String get backlogEditorSaved => 'Lignes enregistrées';

  @override
  String get terminalEditorSubtitle =>
      'Le programme écrit le fichier quand on le lui dit, et l’application le relit.';

  @override
  String get terminalQuitTooltip =>
      'Demander au programme de se fermer ; il refuse tant que quelque chose n’est pas écrit, ce qui est sa règle et non celle de l’application';

  @override
  String get terminalClose => 'Fermer';

  @override
  String get terminalNoCommand =>
      'Aucune commande à lancer. Nommez-en une dans les réglages.';

  @override
  String terminalDidNotStart(String command, String error) {
    return '$command n’a pas pu démarrer : $error';
  }

  @override
  String get terminalEndedEarly =>
      'La commande s’est terminée dès qu’elle avait commencé. Ce qu’elle a dit est à l’écran.';

  @override
  String get terminalNotHere =>
      'Cette version de l’application ne peut pas ouvrir de programme.';

  @override
  String get terminalOpenTooltip => 'Ouvrir dans un éditeur de terminal';

  @override
  String get prefsSectionTerminal => 'Un éditeur de terminal';

  @override
  String get terminalEnableTitle =>
      'Écrire le texte dans un éditeur de terminal';

  @override
  String get terminalEnableSubtitle =>
      'Un jour, une note ou le tas ouvert dans le programme que vous nommez, sur un terminal dessiné dans l’application. Le programme écrit le fichier quand on le lui dit, et l’application le relit. Là où l’éditeur de l’application répare les titres d’un jour, celui-ci écrit ce qu’on lui donne.';

  @override
  String get terminalCommandTitle => 'La commande qui ouvre un fichier';

  @override
  String get terminalCommandExplanation =>
      'Elle s’exécute dans un shell, écrivez-la comme vous la taperiez. PLANETXT_FILE est le fichier et PLANETXT_LINE la ligne où ouvrir, 0 quand rien n’est demandé ; PLANETXT_BACKGROUND est sombre ou clair, la couleur de la page, et PLANETXT_SWAPDIR un dossier pour ce qu’un programme laisse à côté d’un fichier ouvert.';

  @override
  String get terminalFontTitle => 'Les lettres du terminal';

  @override
  String get terminalFontFamilyHint =>
      'Famille de police, vide pour le monospace du système';

  @override
  String get terminalFontSizeLabel => 'Taille des lettres';

  @override
  String get terminalFontNote =>
      'Un fichier déjà ouvert garde les lettres avec lesquelles il s’est ouvert.';

  @override
  String get terminalCommandReset =>
      'Revenir à la commande que l’application suggère';
}
