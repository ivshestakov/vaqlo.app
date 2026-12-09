import Foundation

/// Строки оболочки окна: боковая панель, панель инструментов, «Сегодня», дровер, главное меню.
/// Отдельно от основной таблицы — как почта.
extension Strings {
    static let shell: [String: Tr] = [
        // — Раздел «Записи» и тестовая сборка —
        "nav.recordings": t("Записи", "Recordings", "Enregistrements", "Grabaciones", "Gravações", "Aufnahmen", "Registrazioni"),
        // — Раздел «Календарь» —
        "nav.calendar": t("Календар", "Calendar", "Calendrier", "Calendario", "Calendário", "Kalender", "Calendario"),
        "cal.mode": t("Вигляд календаря", "Calendar view", "Vue du calendrier", "Vista del calendario", "Vista do calendário", "Kalenderansicht", "Vista calendario"),
        "cal.prev": t("Назад", "Previous", "Précédent", "Anterior", "Anterior", "Zurück", "Precedente"),
        "cal.next": t("Далі", "Next", "Suivant", "Siguiente", "Seguinte", "Weiter", "Successivo"),
        "cal.openDay": t("Відкрити день", "Open day", "Ouvrir le jour", "Abrir el día", "Abrir o dia", "Tag öffnen", "Apri il giorno"),
        "cal.recording": t("Запис", "Recording", "Enregistrement", "Grabación", "Gravação", "Aufnahme", "Registrazione"),
        "cal.more": t("ще %d", "%d more", "%d de plus", "%d más", "mais %d", "%d weitere", "altri %d"),
        "cal.meetingsCount": t("Зустрічей: %d", "Meetings: %d", "Réunions : %d", "Reuniones: %d", "Reuniões: %d", "Meetings: %d", "Riunioni: %d"),
        "cal.recorded": t("записано %@", "%@ recorded", "%@ enregistrés", "%@ grabados", "%@ gravados", "%@ aufgenommen", "%@ registrati"),
        "cal.min": t("%d хв", "%d min", "%d min", "%d min", "%d min", "%d Min.", "%d min"),
        "cal.hmin": t("%d год %d хв", "%d h %d min", "%d h %d min", "%d h %d min", "%d h %d min", "%d Std. %d Min.", "%d h %d min"),
        "cal.close": t("Закрити панель", "Close panel", "Fermer le panneau", "Cerrar el panel", "Fechar o painel", "Bereich schließen", "Chiudi il pannello"),
        "cal.empty.title": t("Оберіть зустріч або запис", "Select a meeting or recording", "Sélectionnez une réunion ou un enregistrement", "Selecciona una reunión o una grabación", "Selecione uma reunião ou gravação", "Wählen Sie ein Meeting oder eine Aufnahme", "Seleziona una riunione o una registrazione"),
        "dev.refuse.title": t("Працює звичайний sra4", "sra4 is already running", "sra4 est déjà ouvert", "sra4 ya está abierto", "O sra4 já está aberto", "sra4 läuft bereits", "sra4 è già in esecuzione"),
        "dev.refuse.body": t("Тестова збірка не працює одночасно зі звичайним sra4: обидві записують зустрічі в одну папку. Закрийте sra4 в рядку меню й відкрийте тестову збірку знову.", "The test build doesn’t run alongside the regular sra4: both record meetings into the same folder. Quit sra4 from the menu bar and open the test build again.", "La version de test ne fonctionne pas en même temps que sra4 : les deux enregistrent les réunions dans le même dossier. Quittez sra4 depuis la barre des menus, puis rouvrez la version de test.", "La versión de prueba no funciona a la vez que sra4: ambas graban las reuniones en la misma carpeta. Cierra sra4 desde la barra de menús y vuelve a abrir la versión de prueba.", "A versão de teste não funciona em simultâneo com o sra4: ambas gravam as reuniões na mesma pasta. Feche o sra4 na barra de menus e abra novamente a versão de teste.", "Die Testversion läuft nicht gleichzeitig mit sra4: Beide nehmen Meetings im selben Ordner auf. Beenden Sie sra4 über die Menüleiste und öffnen Sie die Testversion erneut.", "La versione di prova non funziona insieme a sra4: entrambe registrano le riunioni nella stessa cartella. Chiudi sra4 dalla barra dei menu e riapri la versione di prova."),
        "dev.yield.title": t("Тестова збірка закрилася", "Test build closed", "Version de test fermée", "Versión de prueba cerrada", "Versão de teste fechada", "Testversion beendet", "Versione di prova chiusa"),
        "dev.yield.body": t("Запустився звичайний sra4. Якщо йшов запис, його збережено.", "The regular sra4 started. If a recording was in progress, it has been saved.", "sra4 a démarré. Si un enregistrement était en cours, il a été sauvegardé.", "Se ha iniciado sra4. Si había una grabación en curso, se ha guardado.", "O sra4 foi iniciado. Se havia uma gravação em curso, foi guardada.", "sra4 wurde gestartet. Eine laufende Aufnahme wurde gespeichert.", "sra4 è stato avviato. Se era in corso una registrazione, è stata salvata."),

        // — Боковая панель —
        "side.today": t("Сьогодні", "Today", "Aujourd’hui", "Hoy", "Hoje", "Heute", "Oggi"),
        "side.meetings": t("Зустрічі", "Meetings", "Réunions", "Reuniones", "Reuniões", "Meetings", "Riunioni"),
        "side.nav": t("Розділи", "Sections", "Sections", "Secciones", "Secções", "Bereiche", "Sezioni"),
        "side.settings": t("Налаштування ⌘,", "Settings ⌘,", "Réglages ⌘,", "Ajustes ⌘,", "Definições ⌘,", "Einstellungen ⌘,", "Impostazioni ⌘,"),
        "side.model.free": t("Модель вільна", "Model idle", "Modèle disponible", "Modelo libre", "Modelo livre", "Modell frei", "Modello libero"),
        "side.model.summary": t("Модель пише підсумок", "Model is writing a summary", "Le modèle rédige un résumé", "El modelo escribe un resumen", "O modelo está a escrever um resumo", "Modell schreibt eine Zusammenfassung", "Il modello scrive un riepilogo"),
        "side.model.transcribing": t("Транскрибую запис", "Transcribing a recording", "Transcription d’un enregistrement", "Transcribiendo una grabación", "A transcrever uma gravação", "Aufnahme wird transkribiert", "Trascrivo una registrazione"),

        // — Панель инструментов —
        "tb.recs.count": t("Записів: %d", "Recordings: %d", "Enregistrements : %d", "Grabaciones: %d", "Gravações: %d", "Aufnahmen: %d", "Registrazioni: %d"),
        "tb.recs.pending": t("Записів: %d · не оброблено: %d", "Recordings: %d · unprocessed: %d", "Enregistrements : %d · non traités : %d", "Grabaciones: %d · sin procesar: %d", "Gravações: %d · por processar: %d", "Aufnahmen: %d · unbearbeitet: %d", "Registrazioni: %d · da elaborare: %d"),
        "tb.search.close": t("Закрити пошук", "Close search", "Fermer la recherche", "Cerrar la búsqueda", "Fechar a pesquisa", "Suche schließen", "Chiudi la ricerca"),

        // — «Сегодня» —
        "today.day": t("День", "Day", "Journée", "Día", "Dia", "Tag", "Giornata"),
        "today.day.empty": t("Сьогодні зустрічей немає.", "No meetings today.", "Aucune réunion aujourd’hui.", "Hoy no hay reuniones.", "Hoje não há reuniões.", "Heute keine Meetings.", "Nessuna riunione oggi."),
        "today.recs": t("Свіжі записи", "Recent recordings", "Enregistrements récents", "Grabaciones recientes", "Gravações recentes", "Neue Aufnahmen", "Registrazioni recenti"),
        "today.recs.empty": t("Записів за вчора й сьогодні немає.", "No recordings from yesterday or today.", "Aucun enregistrement d’hier ni d’aujourd’hui.", "No hay grabaciones de ayer ni de hoy.", "Não há gravações de ontem nem de hoje.", "Keine Aufnahmen von gestern oder heute.", "Nessuna registrazione di ieri o di oggi."),
        "today.untitledMeeting": t("Без назви", "Untitled", "Sans titre", "Sin título", "Sem título", "Ohne Titel", "Senza titolo"),
        "today.untitledRecording": t("Запис о %@", "Recording at %@", "Enregistrement à %@", "Grabación a las %@", "Gravação às %@", "Aufnahme um %@", "Registrazione delle %@"),

        // — Дровер —
        "drawer.recording": t("Запис", "Recording", "Enregistrement", "Grabación", "Gravação", "Aufnahme", "Registrazione"),
        "drawer.event": t("Зустріч", "Meeting", "Réunion", "Reunión", "Reunião", "Meeting", "Riunione"),
        "drawer.details": t("%@: подробиці", "%@: details", "%@ : détails", "%@: detalles", "%@: detalhes", "%@: Details", "%@: dettagli"),
        "drawer.back": t("Назад: %@", "Back: %@", "Retour : %@", "Atrás: %@", "Voltar: %@", "Zurück: %@", "Indietro: %@"),
        "drawer.close": t("Закрити (Esc)", "Close (Esc)", "Fermer (Échap)", "Cerrar (Esc)", "Fechar (Esc)", "Schließen (Esc)", "Chiudi (Esc)"),
        "drawer.openRecording": t("Відкрити запис", "Open recording", "Ouvrir l’enregistrement", "Abrir la grabación", "Abrir a gravação", "Aufnahme öffnen", "Apri la registrazione"),
        "drawer.missing": t("Цього більше немає: запис у кошику або зустріч видалено з календаря.", "This is gone: the recording is in the trash or the meeting was removed from the calendar.", "Cet élément n’existe plus : l’enregistrement est dans la corbeille ou la réunion a été supprimée du calendrier.", "Ya no existe: la grabación está en la papelera o la reunión se eliminó del calendario.", "Já não existe: a gravação está no lixo ou a reunião foi removida do calendário.", "Nicht mehr vorhanden: Die Aufnahme liegt im Papierkorb oder das Meeting wurde aus dem Kalender gelöscht.", "Non c’è più: la registrazione è nel cestino o la riunione è stata rimossa dal calendario."),
        "drawer.when": t("Коли", "When", "Quand", "Cuándo", "Quando", "Wann", "Quando"),
        "drawer.where": t("Де", "Where", "Où", "Dónde", "Onde", "Wo", "Dove"),
        "drawer.organizer": t("Організатор", "Organizer", "Organisateur", "Organizador", "Organizador", "Organisator", "Organizzatore"),
        "drawer.people": t("Учасники", "Attendees", "Participants", "Participantes", "Participantes", "Teilnehmer", "Partecipanti"),
        "drawer.summary": t("Підсумок", "Summary", "Résumé", "Resumen", "Resumo", "Zusammenfassung", "Riepilogo"),
        "drawer.transcript": t("З транскрипту", "From the transcript", "Extrait de la transcription", "De la transcripción", "Da transcrição", "Aus dem Transkript", "Dalla trascrizione"),
        "drawer.transcriptMore": t("Увесь транскрипт і плеєр — у записі.", "The full transcript and player are in the recording.", "La transcription complète et le lecteur sont dans l’enregistrement.", "La transcripción completa y el reproductor están en la grabación.", "A transcrição completa e o leitor estão na gravação.", "Vollständiges Transkript und Player findest du in der Aufnahme.", "La trascrizione completa e il lettore sono nella registrazione."),
        "drawer.recordingNow": t("Запис іще триває.", "Still recording.", "Enregistrement en cours.", "La grabación sigue en curso.", "A gravação ainda está a decorrer.", "Die Aufnahme läuft noch.", "Registrazione ancora in corso."),
        "drawer.notTranscribed": t("Ще не транскрибовано.", "Not transcribed yet.", "Pas encore transcrit.", "Aún sin transcribir.", "Ainda não transcrito.", "Noch nicht transkribiert.", "Non ancora trascritto."),
        "drawer.join": t("Відкрити %@", "Open %@", "Ouvrir %@", "Abrir %@", "Abrir %@", "%@ öffnen", "Apri %@"),
        "drawer.notes": t("Опис", "Description", "Description", "Descripción", "Descrição", "Beschreibung", "Descrizione"),
        "drawer.eventRecordings": t("Записи цієї зустрічі", "Recordings of this meeting", "Enregistrements de cette réunion", "Grabaciones de esta reunión", "Gravações desta reunião", "Aufnahmen dieses Meetings", "Registrazioni di questa riunione"),

        // — Метки —
        "chip.upcoming": t("наступна", "next", "suivante", "siguiente", "seguinte", "als Nächstes", "prossima"),
        "chip.rec.done": t("готово", "done", "terminé", "listo", "pronto", "fertig", "pronto"),
        "chip.rec.transcribing": t("транскрибується", "transcribing", "transcription", "transcribiendo", "a transcrever", "wird transkribiert", "in trascrizione"),
        "chip.rec.recording": t("іде запис", "recording", "en cours", "grabando", "a gravar", "läuft", "in registrazione"),
        "chip.rec.pending": t("не оброблено", "unprocessed", "non traité", "sin procesar", "por processar", "unbearbeitet", "da elaborare"),

        // — Главное меню —
        "mainmenu.hide": t("Сховати sra4", "Hide sra4", "Masquer sra4", "Ocultar sra4", "Ocultar o sra4", "sra4 ausblenden", "Nascondi sra4"),
        "mainmenu.hideOthers": t("Сховати інші", "Hide Others", "Masquer les autres", "Ocultar otros", "Ocultar outros", "Andere ausblenden", "Nascondi altre"),
        "mainmenu.showAll": t("Показати всі", "Show All", "Tout afficher", "Mostrar todo", "Mostrar tudo", "Alle einblenden", "Mostra tutte"),
        "mainmenu.edit": t("Редагування", "Edit", "Édition", "Edición", "Edição", "Bearbeiten", "Modifica"),
        "mainmenu.undo": t("Скасувати", "Undo", "Annuler", "Deshacer", "Desfazer", "Widerrufen", "Annulla"),
        "mainmenu.redo": t("Повторити", "Redo", "Rétablir", "Rehacer", "Refazer", "Wiederholen", "Ripeti"),
        "mainmenu.cut": t("Вирізати", "Cut", "Couper", "Cortar", "Cortar", "Ausschneiden", "Taglia"),
        "mainmenu.copy": t("Копіювати", "Copy", "Copier", "Copiar", "Copiar", "Kopieren", "Copia"),
        "mainmenu.paste": t("Вставити", "Paste", "Coller", "Pegar", "Colar", "Einsetzen", "Incolla"),
        "mainmenu.selectAll": t("Вибрати все", "Select All", "Tout sélectionner", "Seleccionar todo", "Selecionar tudo", "Alles auswählen", "Seleziona tutto"),
        "mainmenu.window": t("Вікно", "Window", "Fenêtre", "Ventana", "Janela", "Fenster", "Finestra"),
        "mainmenu.minimize": t("Згорнути", "Minimize", "Placer dans le Dock", "Minimizar", "Minimizar", "Im Dock ablegen", "Contrai"),
        "mainmenu.zoom": t("Масштабувати", "Zoom", "Réduire/agrandir", "Zoom", "Zoom", "Zoomen", "Ridimensiona"),
        "mainmenu.close": t("Закрити", "Close", "Fermer", "Cerrar", "Fechar", "Schließen", "Chiudi"),
    ]

    static let shellRu: [String: String] = [
        "nav.recordings": "Записи",
        "nav.calendar": "Календарь",
        "cal.mode": "Вид календаря",
        "cal.prev": "Назад",
        "cal.next": "Вперёд",
        "cal.openDay": "Открыть день",
        "cal.recording": "Запись",
        "cal.more": "ещё %d",
        "cal.meetingsCount": "Встреч: %d",
        "cal.recorded": "записано %@",
        "cal.min": "%d мин",
        "cal.hmin": "%d ч %d мин",
        "cal.close": "Закрыть панель",
        "cal.empty.title": "Выберите встречу или запись",
        "dev.refuse.title": "Запущен обычный sra4",
        "dev.refuse.body": "Тестовая сборка не работает одновременно с обычным sra4: обе записывают встречи в одну папку. Закройте sra4 в строке меню и откройте тестовую сборку снова.",
        "dev.yield.title": "Тестовая сборка закрылась",
        "dev.yield.body": "Запустился обычный sra4. Если шла запись, она сохранена.",
        // — Боковая панель —
        "side.today": "Сегодня",
        "side.meetings": "Встречи",
        "side.nav": "Разделы",
        "side.settings": "Настройки ⌘,",
        "side.model.free": "Модель свободна",
        "side.model.summary": "Модель пишет саммари",
        "side.model.transcribing": "Транскрибирую запись",

        // — Панель инструментов —
        "tb.recs.count": "Записей: %d",
        "tb.recs.pending": "Записей: %d · не обработано: %d",
        "tb.search.close": "Закрыть поиск",

        // — «Сегодня» —
        "today.day": "День",
        "today.day.empty": "Сегодня встреч нет.",
        "today.recs": "Свежие записи",
        "today.recs.empty": "Записей за вчера и сегодня нет.",
        "today.untitledMeeting": "Без названия",
        "today.untitledRecording": "Запись в %@",

        // — Дровер —
        "drawer.recording": "Запись",
        "drawer.event": "Встреча",
        "drawer.details": "%@: подробности",
        "drawer.back": "Назад: %@",
        "drawer.close": "Закрыть (Esc)",
        "drawer.openRecording": "Открыть запись",
        "drawer.missing": "Этого больше нет: запись в корзине или встречу удалили из календаря.",
        "drawer.when": "Когда",
        "drawer.where": "Где",
        "drawer.organizer": "Организатор",
        "drawer.people": "Участники",
        "drawer.summary": "Саммари",
        "drawer.transcript": "Из транскрипта",
        "drawer.transcriptMore": "Весь транскрипт и плеер — в записи.",
        "drawer.recordingNow": "Запись ещё идёт.",
        "drawer.notTranscribed": "Ещё не транскрибировано.",
        "drawer.join": "Открыть %@",
        "drawer.notes": "Описание",
        "drawer.eventRecordings": "Записи этой встречи",

        // — Метки —
        "chip.upcoming": "следующая",
        "chip.rec.done": "готово",
        "chip.rec.transcribing": "транскрибируется",
        "chip.rec.recording": "идёт запись",
        "chip.rec.pending": "не обработано",

        // — Главное меню —
        "mainmenu.hide": "Скрыть sra4",
        "mainmenu.hideOthers": "Скрыть остальные",
        "mainmenu.showAll": "Показать все",
        "mainmenu.edit": "Правка",
        "mainmenu.undo": "Отменить",
        "mainmenu.redo": "Повторить",
        "mainmenu.cut": "Вырезать",
        "mainmenu.copy": "Копировать",
        "mainmenu.paste": "Вставить",
        "mainmenu.selectAll": "Выбрать всё",
        "mainmenu.window": "Окно",
        "mainmenu.minimize": "Свернуть",
        "mainmenu.zoom": "Изменить масштаб",
        "mainmenu.close": "Закрыть",
    ]
}
