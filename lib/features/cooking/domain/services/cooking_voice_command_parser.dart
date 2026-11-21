class CookingVoiceCommand {
  const CookingVoiceCommand({
    required this.action,
    required this.words,
    this.stepNumber,
    this.seconds,
    this.subject,
  });

  final VoiceCommandAction action;
  final String words;
  final int? stepNumber;
  final int? seconds;
  final String? subject;
}

enum VoiceCommandAction {
  nextStep,
  previousStep,
  repeatStep,
  readCurrentStep,
  readIngredients,
  goToStep,
  openIngredients,
  closeIngredients,
  scrollIngredientsDown,
  scrollIngredientsUp,
  startTimer,
  pauseTimer,
  resumeTimer,
  restartTimer,
  stopTimer,
  timerRemaining,
  addTimerTime,
  nextMedia,
  previousMedia,
  playVideo,
  pauseVideo,
  scrollStepDown,
  scrollStepUp,
  explainStep,
  substitutionHelp,
  scaleServings,
  reduceSpice,
  addToShopping,
  markIngredientUsed,
  saveLeftovers,
  stopListening,
  cancelCommand,
  undoCommand,
  whatHeard,
  repeatLastResponse,
  voiceHelp,
  tasteRescue,
}

String cookingVoiceLocaleId(String languageCode) {
  final normalized = languageCode.trim().replaceAll('-', '_').toLowerCase();
  if (normalized.startsWith('id')) return 'id_ID';
  if (normalized.startsWith('en')) return 'en_US';
  return 'en_US';
}

VoiceCommandAction? cookingVoiceCommandForWords(
  String words, {
  required String languageCode,
}) {
  return parseCookingVoiceCommand(words, languageCode: languageCode)?.action;
}

CookingVoiceCommand? parseCookingVoiceCommand(
  String words, {
  required String languageCode,
}) {
  final cleanWords = _normalizeWords(words);
  if (cleanWords.isEmpty) return null;

  final isIndonesian = languageCode.trim().toLowerCase().startsWith('id');
  final parsed = isIndonesian
      ? _parseIndonesian(cleanWords)
      : _parseEnglish(cleanWords);
  if (parsed == null) return null;

  return CookingVoiceCommand(
    action: parsed.action,
    words: cleanWords,
    stepNumber: parsed.stepNumber,
    seconds: parsed.seconds,
    subject: parsed.subject,
  );
}

bool isRepeatedCookingVoiceCommand({
  required String words,
  required VoiceCommandAction action,
  required String? lastWords,
  required VoiceCommandAction? lastAction,
  required DateTime? lastTriggeredAt,
  required DateTime now,
  Duration cooldown = const Duration(milliseconds: 1800),
}) {
  if (lastTriggeredAt == null || lastAction == null) {
    return false;
  }

  final isScrollAction =
      action == VoiceCommandAction.scrollIngredientsDown ||
      action == VoiceCommandAction.scrollIngredientsUp ||
      action == VoiceCommandAction.scrollStepDown ||
      action == VoiceCommandAction.scrollStepUp;

  final dynamicCooldown = isScrollAction
      ? const Duration(milliseconds: 800)
      : cooldown;

  return lastAction == action &&
      now.difference(lastTriggeredAt) < dynamicCooldown;
}

_ParsedCommand? _parseEnglish(String words) {
  if (_hasAny(words, const [
    'what can i say',
    'help',
    'voice help',
    'help me',
    'show help',
    'open help',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.voiceHelp);
  }
  if (_hasAny(words, const [
    'what did you hear',
    'what you heard',
    'what did you hear again',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.whatHeard);
  }
  if (_hasAny(words, const [
    'repeat that',
    'say that again',
    'repeat last response',
    'repeat response',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.repeatLastResponse);
  }
  if (_hasAny(words, const [
    'stop listening',
    'mute voice',
    'turn off voice',
    'stop voice',
    'mute',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.stopListening);
  }
  if (_hasAny(words, const ['cancel command', 'cancel that', 'cancel'])) {
    return const _ParsedCommand(VoiceCommandAction.cancelCommand);
  }
  if (_hasAny(words, const ['undo', 'undo that', 'go back command'])) {
    return const _ParsedCommand(VoiceCommandAction.undoCommand);
  }

  final stepNumber = _extractStepNumber(words, const ['step']);
  if (stepNumber != null &&
      _hasAny(words, const ['go to', 'jump to', 'open step', 'step'])) {
    return _ParsedCommand(VoiceCommandAction.goToStep, stepNumber: stepNumber);
  }

  if (words == 'read' ||
      words == 'speak' ||
      _hasAny(words, const [
        'read current step',
        'read the step',
        'read step',
        'read the step again',
        'read step again',
        'read current step again',
        'read the current step again',
        'say the step',
        'say step',
        'current step',
        'what is the step',
        'what\'s the step',
        'speak step',
        'speak instruction',
        'tell me the step',
        'tell me step',
        'read instructions',
        'read instruction',
        'read it',
        'read text',
        'read the step please',
      ])) {
    return const _ParsedCommand(VoiceCommandAction.readCurrentStep);
  }
  if (_hasAny(words, const [
    'repeat step',
    'repeat instruction',
    'repeat last step',
    'repeat instructions',
    'repeat the step',
    'repeat step again',
    'repeat current step',
    'repeat instructions again',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.repeatStep);
  }
  if (_hasAny(words, const [
    'read ingredients',
    'read ingredient list',
    'say ingredients',
    'what ingredients',
    'read the ingredients',
    'read the ingredient list',
    'read ingredient list again',
    'read ingredients again',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.readIngredients);
  }

  final seconds = _extractDurationSeconds(words);
  if (seconds != null &&
      _hasAny(words, const ['add', 'increase', 'more time', 'extra'])) {
    return _ParsedCommand(
      VoiceCommandAction.addTimerTime,
      seconds: seconds,
      subject: _extractTimerSubject(words),
    );
  }
  if (_hasAny(words, const [
    'time left',
    'timer left',
    'remaining time',
    'how much time',
    'how much time left',
    'how much time is left',
    'timer remaining',
    'remaining time on timer',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.timerRemaining);
  }
  if (_hasAny(words, const [
    'stop timer',
    'end timer',
    'cancel timer',
    'stop the timer',
    'cancel the timer',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.stopTimer);
  }
  if (_hasAny(words, const [
    'restart timer',
    'reset timer',
    'restart',
    'reset',
    'restart the timer',
    'reset the timer',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.restartTimer);
  }
  if (_hasAny(words, const [
        'pause timer',
        'stop timer',
        'pause the timer',
        'hold timer',
      ]) ||
      (words == 'pause' &&
          !words.contains('video') &&
          !words.contains('media'))) {
    return const _ParsedCommand(VoiceCommandAction.pauseTimer);
  }
  if (_hasAny(words, const [
    'resume timer',
    'continue timer',
    'resume',
    'resume the timer',
    'continue',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.resumeTimer);
  }
  if (_hasAny(words, const [
    'start timer',
    'begin timer',
    'play timer',
    'start the timer',
    'set timer',
    'timer',
    'create timer',
    'new timer',
    'start a timer',
    'start timer for',
  ])) {
    return _ParsedCommand(VoiceCommandAction.startTimer, seconds: seconds);
  }

  if (_hasAny(words, const [
    'explain this',
    'explain step',
    'what does this mean',
    'how do i do this',
    'explain the step',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.explainStep);
  }
  if (_hasAny(words, const [
    'substitute',
    'replacement',
    'what can i use instead',
    'swap ingredient',
  ])) {
    return _ParsedCommand(
      VoiceCommandAction.substitutionHelp,
      subject: _subjectAfter(words, const ['substitute', 'replacement for']),
    );
  }
  if (_hasAny(words, const [
    'scale serving',
    'change serving',
    'double recipe',
    'halve recipe',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.scaleServings);
  }
  if (_hasAny(words, const ['less spicy', 'reduce spice', 'make it milder'])) {
    return const _ParsedCommand(VoiceCommandAction.reduceSpice);
  }
  if (_hasAny(words, const [
    'taste rescue',
    'emergency',
    'kitchen emergency',
    'taste fix',
    'fix taste',
    'too salty',
    'too spicy',
    'too sweet',
    'too sour',
    'too bitter',
    'sauce too runny',
    'sauce too thick',
    'burnt',
    'burnt bottom',
    'too oily',
    'dry meat',
    'help taste',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.tasteRescue);
  }
  if (_hasAny(words, const [
    'add to shopping',
    ' to shopping',
    'shopping list',
    'buy this',
    'buy ',
    'out of ',
    'i am out of',
    "i'm out of",
  ])) {
    return _ParsedCommand(
      VoiceCommandAction.addToShopping,
      subject: _englishShoppingSubject(words),
    );
  }
  if (_hasAny(words, const [
    'mark used',
    'mark ',
    'used ingredient',
    'i used',
    'used ',
  ])) {
    return _ParsedCommand(
      VoiceCommandAction.markIngredientUsed,
      subject: _englishUsedSubject(words),
    );
  }
  if (_hasAny(words, const ['save leftovers', 'leftover', 'leftovers'])) {
    return _ParsedCommand(
      VoiceCommandAction.saveLeftovers,
      subject: _englishLeftoverSubject(words),
    );
  }

  if (_hasAny(words, const [
    'play video',
    'resume video',
    'start video',
    'play media',
    'play the video',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.playVideo);
  }
  if (_hasAny(words, const [
    'pause video',
    'stop video',
    'pause media',
    'pause the video',
    'stop the video',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.pauseVideo);
  }
  if (_hasAny(words, const [
    'next media',
    'next image',
    'next video',
    'next photo',
    'next picture',
    'forward media',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.nextMedia);
  }
  if (_hasAny(words, const [
    'previous media',
    'previous image',
    'previous video',
    'previous photo',
    'previous picture',
    'back media',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.previousMedia);
  }
  if (_hasAny(words, const [
    'scroll list',
    'scroll ingredients',
    'ingredients list',
    'list down',
    'list up',
    'scroll ingredients down',
    'scroll ingredients up',
    'scroll list down',
    'scroll list up',
    'scroll the ingredient list down',
    'scroll the ingredient list up',
  ])) {
    if (words.contains('up')) {
      return const _ParsedCommand(VoiceCommandAction.scrollIngredientsUp);
    }
    return const _ParsedCommand(VoiceCommandAction.scrollIngredientsDown);
  }
  if (_hasAny(words, const [
    'scroll step',
    'scroll instruction',
    'step down',
    'step up',
    'scroll text',
    'scroll',
    'down',
    'up',
    'move up',
    'move down',
    'go up',
    'go down',
    'scroll step down',
    'scroll step up',
    'scroll instruction down',
    'scroll instruction up',
    'scroll down',
    'scroll up',
  ])) {
    if (_hasAny(words, const ['up', 'go up', 'move up'])) {
      return const _ParsedCommand(VoiceCommandAction.scrollStepUp);
    }
    return const _ParsedCommand(VoiceCommandAction.scrollStepDown);
  }
  if (_hasAny(words, const [
    'hide ingredients',
    'close ingredients',
    'hide list',
    'close list',
    'hide',
    'close',
    'close ingredient list',
    'hide ingredient list',
    'close drawer',
    'hide drawer',
    'close panel',
    'hide panel',
    'close the ingredients list',
    'hide the ingredients list',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.closeIngredients);
  }
  if (_hasAny(words, const [
    'show ingredients',
    'open ingredients',
    'ingredients list',
    'view ingredients',
    'ingredients',
    'open list',
    'show list',
    'open ingredient list',
    'show ingredient list',
    'view ingredient list',
    'open drawer',
    'show drawer',
    'open the ingredients list',
    'show the ingredients list',
    'open panel',
    'show panel',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.openIngredients);
  }
  if (_hasAny(words, const [
    'back',
    'previous',
    'go back',
    'previous step',
    'last step',
    'last',
    'go to previous step',
    'go to previous',
    'previous instruction',
    'step back',
    'back step',
    'go back a step',
    'go back to previous step',
    'back to previous',
    'previous step please',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.previousStep);
  }
  if (_hasAny(words, const [
    'next',
    'next step',
    'forward',
    'go forward',
    'continue',
    'next instruction',
    'go to next step',
    'go to next',
    'advance',
    'step forward',
    'go forward a step',
    'next please',
    'go to the next step',
    'go next',
    'next step please',
    'read next step',
    'read next',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.nextStep);
  }
  return null;
}

_ParsedCommand? _parseIndonesian(String words) {
  if (_hasAny(words, const [
    'bisa bilang apa',
    'bantuan suara',
    'tolong',
    'bantuan',
    'buka bantuan',
    'tampilkan bantuan',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.voiceHelp);
  }
  if (_hasAny(words, const [
    'apa yang terdengar',
    'tadi dengar apa',
    'dengar apa',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.whatHeard);
  }
  if (_hasAny(words, const ['ulangi itu', 'katakan lagi', 'ulangi respon'])) {
    return const _ParsedCommand(VoiceCommandAction.repeatLastResponse);
  }
  if (_hasAny(words, const [
    'berhenti mendengarkan',
    'matikan suara',
    'diam dulu',
    'berhenti dengar',
    'stop dengar',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.stopListening);
  }
  if (_hasAny(words, const [
    'batalkan perintah',
    'batal itu',
    'batalkan',
    'batal',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.cancelCommand);
  }
  if (_hasAny(words, const ['undo', 'urungkan', 'batalkan tadi'])) {
    return const _ParsedCommand(VoiceCommandAction.undoCommand);
  }

  final stepNumber = _extractStepNumber(words, const ['langkah']);
  if (stepNumber != null &&
      _hasAny(words, const ['ke langkah', 'buka langkah', 'langkah'])) {
    return _ParsedCommand(VoiceCommandAction.goToStep, stepNumber: stepNumber);
  }

  if (words == 'baca' ||
      words == 'bacakan' ||
      _hasAny(words, const [
        'bacakan langkah',
        'baca langkah',
        'baca instruksi',
        'bacakan instruksi',
        'langkah sekarang',
        'instruksi sekarang',
        'apa langkahnya',
        'apa instruksinya',
        'baca teks',
        'baca langkah lagi',
        'bacakan langkah lagi',
        'bacakan langkah ini lagi',
        'baca langkah ini lagi',
        'baca langkah sekarang lagi',
        'bacakan langkah sekarang lagi',
        'ulangi langkah',
        'ulang langkah',
      ])) {
    return const _ParsedCommand(VoiceCommandAction.readCurrentStep);
  }
  if (_hasAny(words, const [
    'ulang langkah',
    'ulangi langkah',
    'ulang instruksi',
    'ulangi langkah ini',
    'ulang langkah ini',
    'ulangi instruksi ini',
    'ulangi langkah lagi',
    'ulang langkah lagi',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.repeatStep);
  }
  if (_hasAny(words, const [
    'bacakan bahan',
    'baca bahan',
    'daftar bahan',
    'apa saja bahannya',
    'bacakan daftar bahan',
    'baca daftar bahan',
    'baca bahan-bahan',
    'bacakan bahan-bahan',
    'bacakan bahan lagi',
    'baca bahan lagi',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.readIngredients);
  }

  final seconds = _extractDurationSeconds(words);
  if (seconds != null &&
      _hasAny(words, const ['tambah', 'tambahkan', 'waktu lagi', 'ekstra'])) {
    return _ParsedCommand(
      VoiceCommandAction.addTimerTime,
      seconds: seconds,
      subject: _extractTimerSubject(words),
    );
  }
  if (_hasAny(words, const [
    'sisa waktu',
    'timer berapa lama',
    'berapa menit lagi',
    'waktu tersisa',
    'sisa waktu timer',
    'berapa lama lagi',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.timerRemaining);
  }
  if (_hasAny(words, const [
    'stop timer',
    'hentikan timer',
    'matikan timer',
    'batalkan timer',
    'hentikan timernya',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.stopTimer);
  }
  if (_hasAny(words, const [
    'restart timer',
    'ulang timer',
    'ulangi timer',
    'reset timer',
    'reset',
    'ulangi timernya',
    'setel ulang timer',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.restartTimer);
  }
  if (_hasAny(words, const [
    'pause timer',
    'jeda timer',
    'stop timer',
    'jeda timernya',
    'hentikan sementara timer',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.pauseTimer);
  }
  if (_hasAny(words, const [
    'lanjutkan timer',
    'resume timer',
    'lanjut timer',
    'lanjutkan timernya',
    'lanjutkan',
    'mulai lagi timer',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.resumeTimer);
  }
  if (_hasAny(words, const [
    'mulai timer',
    'start timer',
    'jalankan timer',
    'nyalakan timer',
    'timer',
    'setel timer',
    'buat timer',
    'mulai timer untuk',
    'setel timer untuk',
  ])) {
    return _ParsedCommand(VoiceCommandAction.startTimer, seconds: seconds);
  }

  if (_hasAny(words, const [
    'jelaskan ini',
    'jelaskan langkah',
    'maksudnya apa',
    'caranya bagaimana',
    'jelaskan langkah ini',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.explainStep);
  }
  if (_hasAny(words, const [
    'pengganti',
    'substitusi',
    'bisa diganti apa',
    'ganti bahan',
  ])) {
    return _ParsedCommand(
      VoiceCommandAction.substitutionHelp,
      subject: _subjectAfter(words, const ['pengganti', 'ganti']),
    );
  }
  if (_hasAny(words, const [
    'ubah porsi',
    'atur porsi',
    'dobel resep',
    'setengah resep',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.scaleServings);
  }
  if (_hasAny(words, const [
    'kurangi pedas',
    'jangan terlalu pedas',
    'lebih mild',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.reduceSpice);
  }
  if (_hasAny(words, const [
    'taste rescue',
    'pertolongan rasa',
    'perbaiki rasa',
    'bantuan rasa',
    'darurat dapur',
    'terlalu asin',
    'keasinan',
    'terlalu pedas',
    'kepedasan',
    'terlalu manis',
    'kemanisan',
    'terlalu asam',
    'kecut',
    'terlalu pahit',
    'kepahitan',
    'terlalu encer',
    'terlalu kental',
    'gosong',
    'terlalu berminyak',
    'daging alot',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.tasteRescue);
  }
  if (_hasAny(words, const [
    'tambah ke belanja',
    'masukkan belanja',
    'tambahkan',
    'beli ini',
    'beli ',
    'habis',
  ])) {
    return _ParsedCommand(
      VoiceCommandAction.addToShopping,
      subject: _indonesianShoppingSubject(words),
    );
  }
  if (_hasAny(words, const [
    'tandai terpakai',
    'sudah pakai',
    'sudah dipakai',
    'saya pakai',
    'aku pakai',
    'terpakai',
  ])) {
    return _ParsedCommand(
      VoiceCommandAction.markIngredientUsed,
      subject: _indonesianUsedSubject(words),
    );
  }
  if (_hasAny(words, const ['simpan sisa', 'sisa makanan', 'leftover'])) {
    return _ParsedCommand(
      VoiceCommandAction.saveLeftovers,
      subject: _indonesianLeftoverSubject(words),
    );
  }

  if (_hasAny(words, const [
    'media berikutnya',
    'gambar berikutnya',
    'video berikutnya',
    'foto berikutnya',
    'media selanjutnya',
    'gambar selanjutnya',
    'media depan',
    'media maju',
    'foto depan',
    'gambar depan',
    'video depan',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.nextMedia);
  }
  if (_hasAny(words, const [
    'media sebelumnya',
    'gambar sebelumnya',
    'video sebelumnya',
    'foto sebelumnya',
    'media mundur',
    'media belakang',
    'foto belakang',
    'gambar belakang',
    'video belakang',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.previousMedia);
  }
  if (_hasAny(words, const [
    'putar video',
    'mainkan video',
    'putar media',
    'mainkan media',
    'jalankan video',
    'putar',
    'mainkan',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.playVideo);
  }
  if (_hasAny(words, const [
    'jeda video',
    'hentikan video',
    'jeda media',
    'hentikan media',
    'pause video',
    'stop video',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.pauseVideo);
  }
  if (_hasAny(words, const [
    'scroll bahan',
    'scroll daftar',
    'geser bahan',
    'geser daftar',
    'scroll bahan ke bawah',
    'scroll bahan ke atas',
    'geser bahan ke bawah',
    'geser bahan ke atas',
    'scroll daftar ke bawah',
    'scroll daftar ke atas',
    'geser daftar ke bawah',
    'geser daftar ke atas',
  ])) {
    if (_hasAny(words, const ['atas', 'naik'])) {
      return const _ParsedCommand(VoiceCommandAction.scrollIngredientsUp);
    }
    return const _ParsedCommand(VoiceCommandAction.scrollIngredientsDown);
  }
  if (_hasAny(words, const [
    'scroll langkah',
    'scroll instruksi',
    'geser langkah',
    'scroll',
    'geser',
    'ke bawah',
    'turun',
    'bawah',
    'geser ke bawah',
    'geser ke atas',
    'scroll ke bawah',
    'scroll ke atas',
    'geser langkah ke bawah',
    'geser langkah ke atas',
    'scroll langkah ke bawah',
    'scroll langkah ke atas',
  ])) {
    if (_hasAny(words, const ['atas', 'naik', 'ke atas'])) {
      return const _ParsedCommand(VoiceCommandAction.scrollStepUp);
    }
    return const _ParsedCommand(VoiceCommandAction.scrollStepDown);
  }
  if (_hasAny(words, const ['ke atas', 'naik', 'atas'])) {
    return const _ParsedCommand(VoiceCommandAction.scrollStepUp);
  }
  if (_hasAny(words, const ['ke bawah', 'turun', 'bawah'])) {
    return const _ParsedCommand(VoiceCommandAction.scrollStepDown);
  }
  if (_hasAny(words, const [
    'tutup bahan',
    'tutup daftar',
    'sembunyikan bahan',
    'sembunyikan daftar',
    'tutup',
    'tutup daftar bahan',
    'tutup list bahan',
    'sembunyikan daftar bahan',
    'sembunyikan list bahan',
    'tutup panel bahan',
    'sembunyikan panel bahan',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.closeIngredients);
  }
  if (_hasAny(words, const [
    'lihat bahan',
    'buka bahan',
    'daftar bahan',
    'tampilkan bahan',
    'bahan',
    'buka daftar bahan',
    'lihat daftar bahan',
    'tampilkan daftar bahan',
    'buka list bahan',
    'list bahan',
    'buka list',
    'tampilkan list bahan',
    'buka panel bahan',
    'buka laci bahan',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.openIngredients);
  }
  if (_hasAny(words, const [
    'kembali',
    'sebelumnya',
    'mundur',
    'langkah sebelumnya',
    'ke langkah sebelumnya',
    'kembali ke langkah sebelumnya',
    'langkah lalu',
    'langkah kemarin',
    'balik',
    'balik ke langkah sebelumnya',
    'langkah sebelum',
    'mundur langkah',
    'sebelumnya tolong',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.previousStep);
  }
  if (_hasAny(words, const [
    'lanjut',
    'berikutnya',
    'langkah berikutnya',
    'selanjutnya',
    'langkah selanjutnya',
    'lanjut langkah',
    'maju',
    'ke langkah berikutnya',
    'terus',
    'lanjutkan',
    'langkah berikut',
    'maju langkah',
    'ke langkah selanjutnya',
    'langkah berikutnya tolong',
    'langkah selanjutnya tolong',
  ])) {
    return const _ParsedCommand(VoiceCommandAction.nextStep);
  }
  return null;
}

final RegExp _voiceWhitespaceRegex = RegExp(r'\s+');
final Map<String, RegExp> _stepNumberRegexCache = {};
final RegExp _durationRegex = RegExp(
  r'(\d+)\s*(hour|hours|hr|hrs|jam|minute|minutes|min|mins|menit|second|seconds|sec|secs|detik)',
);
final RegExp _timerSubjectRegex = RegExp(r'(?:for|timer)\s+([a-z0-9 ]+)$');
final List<RegExp> _englishShoppingPatterns = [
  RegExp(r'^add\s+(.+?)\s+to\s+(?:the\s+)?shopping(?:\s+list)?$'),
  RegExp(r"^(?:i am|i'm)\s+out\s+of\s+(.+)$"),
  RegExp(r'^out\s+of\s+(.+)$'),
  RegExp(r'^buy\s+(.+)$'),
];
final List<RegExp> _englishUsedPatterns = [
  RegExp(r'^mark\s+(.+?)\s+(?:as\s+)?used$'),
  RegExp(r'^i\s+used\s+(.+)$'),
  RegExp(r'^used\s+(.+)$'),
];
final List<RegExp> _englishLeftoverPatterns = [
  RegExp(r'^save\s+leftover\s+(.+)$'),
  RegExp(r'^save\s+leftovers?\s+(.+)$'),
  RegExp(r'^leftover\s+(.+)$'),
];
final List<RegExp> _indonesianShoppingPatterns = [
  RegExp(r'^(?:tambah|tambahkan|masukkan)\s+(.+?)\s+ke\s+belanja$'),
  RegExp(r'^beli\s+(.+)$'),
  RegExp(r'^(.+?)\s+habis$'),
];
final List<RegExp> _indonesianUsedPatterns = [
  RegExp(r'^tandai\s+(.+?)\s+(?:sudah\s+)?(?:dipakai|terpakai)$'),
  RegExp(r'^(?:saya|aku)\s+pakai\s+(.+)$'),
  RegExp(r'^(.+?)\s+sudah\s+dipakai$'),
];
final List<RegExp> _indonesianLeftoverPatterns = [
  RegExp(r'^simpan\s+sisa\s+(.+)$'),
  RegExp(r'^sisa\s+(.+)$'),
];

String _normalizeWords(String words) {
  return words.trim().toLowerCase().replaceAll(_voiceWhitespaceRegex, ' ');
}

bool _hasAny(String words, List<String> phrases) {
  return phrases.any(words.contains);
}

int? _extractStepNumber(String words, List<String> labels) {
  for (final label in labels) {
    final regex = _stepNumberRegexCache.putIfAbsent(
      label,
      () => RegExp('$label\\s+(\\d+)'),
    );
    final numericMatch = regex.firstMatch(words);
    if (numericMatch != null) {
      return int.tryParse(numericMatch.group(1) ?? '');
    }
  }
  const wordNumbers = <String, int>{
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'satu': 1,
    'dua': 2,
    'tiga': 3,
    'empat': 4,
    'lima': 5,
    'enam': 6,
    'tujuh': 7,
    'delapan': 8,
    'sembilan': 9,
    'sepuluh': 10,
  };
  for (final entry in wordNumbers.entries) {
    if (words.contains(' ${entry.key}') || words.endsWith(entry.key)) {
      return entry.value;
    }
  }
  return null;
}

int? _extractDurationSeconds(String words) {
  final match = _durationRegex.firstMatch(words);
  if (match == null) return null;
  final value = int.tryParse(match.group(1) ?? '');
  final unit = match.group(2) ?? '';
  if (value == null || value <= 0) return null;
  if (unit == 'hour' ||
      unit == 'hours' ||
      unit == 'hr' ||
      unit == 'hrs' ||
      unit == 'jam') {
    return value * 3600;
  }
  if (unit == 'second' ||
      unit == 'seconds' ||
      unit == 'sec' ||
      unit == 'secs' ||
      unit == 'detik') {
    return value;
  }
  return value * 60;
}

String? _extractTimerSubject(String words) {
  final named = _timerSubjectRegex.firstMatch(words);
  return _cleanSubject(named?.group(1));
}

String? _subjectAfter(String words, List<String> markers) {
  for (final marker in markers) {
    final index = words.indexOf(marker);
    if (index < 0) continue;
    return _cleanSubject(words.substring(index + marker.length));
  }
  return null;
}

String? _englishShoppingSubject(String words) {
  return _subjectFromPatterns(words, _englishShoppingPatterns) ??
      _subjectAfter(words, const ['add to shopping', 'buy']);
}

String? _englishUsedSubject(String words) {
  return _subjectFromPatterns(words, _englishUsedPatterns) ??
      _subjectAfter(words, const ['mark used', 'i used']);
}

String? _englishLeftoverSubject(String words) {
  return _subjectFromPatterns(words, _englishLeftoverPatterns);
}

String? _indonesianShoppingSubject(String words) {
  return _subjectFromPatterns(words, _indonesianShoppingPatterns) ??
      _subjectAfter(words, const ['tambah ke belanja', 'beli']);
}

String? _indonesianUsedSubject(String words) {
  return _subjectFromPatterns(words, _indonesianUsedPatterns) ??
      _subjectAfter(words, const ['tandai terpakai', 'saya pakai']);
}

String? _indonesianLeftoverSubject(String words) {
  return _subjectFromPatterns(words, _indonesianLeftoverPatterns);
}

String? _subjectFromPatterns(String words, List<RegExp> patterns) {
  for (final pattern in patterns) {
    final match = pattern.firstMatch(words);
    if (match == null || match.groupCount < 1) continue;
    return _cleanSubject(match.group(1));
  }
  return null;
}

String? _cleanSubject(String? value) {
  final cleaned = value?.trim();
  if (cleaned == null || cleaned.isEmpty) return null;
  return cleaned;
}

class _ParsedCommand {
  const _ParsedCommand(
    this.action, {
    this.stepNumber,
    this.seconds,
    this.subject,
  });

  final VoiceCommandAction action;
  final int? stepNumber;
  final int? seconds;
  final String? subject;
}
