// ignore_for_file: avoid_print
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import '../utils/api_config.dart';
import '../utils/local_story_cache.dart';
import '../widgets/custom_toast.dart';
import 'agentic_audio_director.dart';

/// Azure Neural TTS Service — Expressive Storytelling Edition
/// Uses SSML mstts:express-as styles for emotional, dramatic narration
class AzureTtsService {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;

  bool get isPlaying => _isPlaying;
  AudioPlayer get audioPlayer => _audioPlayer;

  // ── CHARACTER VOICE CATEGORIES ───────────────────────────────────────────
  // Characters are grouped by personality, creature type, and role so each gets
  // an expressive Azure Neural voice, while keeping most characters child/youthful.
  static const String categoryChild = 'child';
  static const String categoryAngry = 'angry';
  static const String categoryWise = 'wise';
  static const String categoryGentle = 'gentle';
  static const String categoryPlayful = 'playful';
  static const String categoryAnimals = 'animals';
  static const String categoryAnimalsTiny = 'animals_tiny';
  static const String categoryAnimalsBig = 'animals_big';
  static const String categoryAnimalsAquatic = 'animals_aquatic';
  static const String categoryMagical = 'magical';
  static const String categoryHeroic = 'heroic';
  static const String categoryRobot = 'robot';

  static const Set<String> animalVoiceCategories = {
    categoryAnimals,
    categoryAnimalsTiny,
    categoryAnimalsBig,
    categoryAnimalsAquatic,
  };

  static const Set<String> supportedVoiceCategories = {
    categoryChild,
    categoryAngry,
    categoryWise,
    categoryGentle,
    categoryPlayful,
    categoryAnimals,
    categoryAnimalsTiny,
    categoryAnimalsBig,
    categoryAnimalsAquatic,
    categoryMagical,
    categoryHeroic,
    categoryRobot,
  };

  /// Returns `true` when [category] belongs to the Animals voice group.
  static bool isAnimalCategory(String category) =>
      animalVoiceCategories.contains(category.trim().toLowerCase());

  /// Descriptive metadata (label, role focus, voice timbre) for each character category.
  static const Map<String, Map<String, String>> categoryProfiles = {
    categoryChild: {
      'label': 'Child / Young Hero',
      'timbre': 'Youthful, clear child-like voices',
    },
    categoryAnimals: {
      'label': 'Animals (Woodland & Companions)',
      'timbre': 'Lively child-friendly critter voices',
    },
    categoryAnimalsTiny: {
      'label': 'Animals — Tiny Critters & Birds',
      'timbre': 'Light, bright child-like chirpy voices',
    },
    categoryAnimalsBig: {
      'label': 'Animals — Big & Mighty Beasts',
      'timbre': 'Warm, deep resonant heavyweight voices',
    },
    categoryAnimalsAquatic: {
      'label': 'Animals — Ocean & River Creatures',
      'timbre': 'Smooth, melodic flowing voices',
    },
    categoryAngry: {
      'label': 'Angry / Grumpy / Fierce Villain',
      'timbre': 'Deep, heavy bass/alto voices',
    },
    categoryWise: {
      'label': 'Wise / Elder / Mentor / Royal',
      'timbre': 'Warm, steady grounded voices',
    },
    categoryGentle: {
      'label': 'Gentle / Shy / Caring',
      'timbre': 'Soft, calm tender voices',
    },
    categoryPlayful: {
      'label': 'Playful / Curious / Silly',
      'timbre': 'Upbeat child & youthful voices',
    },
    categoryMagical: {
      'label': 'Magical / Fairy / Sprite / Starlight',
      'timbre': 'Airy, shimmering melodic voices',
    },
    categoryHeroic: {
      'label': 'Heroic / Brave Explorer / Captain',
      'timbre': 'Confident, clear youthful voices',
    },
    categoryRobot: {
      'label': 'Robot / Clockwork / Toy',
      'timbre': 'Crisp, rhythmic articulated voices',
    },
  };

  /// Returns metadata (`label`, `timbre`) for a category, falling back to `child`.
  static Map<String, String> getCategoryMetadata(String category) {
    final normalized = _normalizeVoiceCategory(category) ?? categoryChild;
    return categoryProfiles[normalized] ?? categoryProfiles[categoryChild]!;
  }

  // ── CERTIFIED EXPRESSIVE GENDERED VOICE POOLS ───────────────────────────
  // Child & youthful voices appear first so general characters mostly sound like kids.
  static const List<String> _maleVoices = [
    'en-US-BrandonNeural',      // Friendly young boy/youth voice
    'en-US-BrianNeural',        // Expressive youthful male voice
    'en-US-DavisNeural',        // Expressive young male, rich emotional range
    'en-US-JasonNeural',        // Adventurous, energetic young male
    'en-US-JacobNeural',        // Clear natural young male voice
    'en-CA-LiamNeural',         // Canadian youthful male accent
    'en-US-EricNeural',         // Calm friendly male voice
    'en-US-AndrewNeural',       // Warm storytelling male voice
    'en-US-GuyNeural',          // Dynamic, heroic, expressive male
    'en-US-ChristopherNeural',  // Clear steady male voice
    'en-US-TonyNeural',         // Strong dramatic male voice
    'en-US-SteffanNeural',      // Deep grounded storyteller male voice
    'en-US-RogerNeural',        // Deep resonant male voice (ideal for angry/fierce)
    'en-GB-RyanNeural',         // British male accent
    'en-AU-WilliamNeural',      // Australian male accent
  ];

  static const List<String> _femaleVoices = [
    'en-US-AnaNeural',          // Authentic young child female voice
    'en-GB-MaisieNeural',       // Authentic British child female voice
    'en-US-SaraNeural',         // Bright, emotional youthful female
    'en-US-AshleyNeural',       // Clear cheerful youthful female
    'en-US-AmberNeural',        // Playful warm youthful female
    'en-US-JennyNeural',        // Expressive, warm heroine
    'en-US-AvaNeural',          // Natural expressive female voice
    'en-US-EmmaNeural',         // Gentle storytelling female voice
    'en-US-NancyNeural',        // Hopeful, gentle, emotive female
    'en-US-JaneNeural',         // Intense, dramatic emotive female
    'en-US-MichelleNeural',     // Deeper firm female voice
    'en-US-CoraNeural',         // Low, warm weighty female voice
    'en-AU-NatashaNeural',      // Australian female accent
    'en-CA-ClaraNeural',        // Canadian female accent
  ];

  // Category-specific gendered pools so each archetype receives an appropriate timbre.
  static const Map<String, Map<String, List<String>>> _categorizedVoices = {
    categoryChild: {
      'female': [
        'en-US-AnaNeural',
        'en-GB-MaisieNeural',
        'en-US-SaraNeural',
        'en-US-AshleyNeural',
        'en-US-AmberNeural',
        'en-US-JennyNeural',
        'en-US-AvaNeural',
        'en-US-EmmaNeural',
      ],
      'male': [
        'en-US-BrandonNeural',
        'en-US-BrianNeural',
        'en-US-DavisNeural',
        'en-US-JasonNeural',
        'en-US-JacobNeural',
        'en-CA-LiamNeural',
        'en-US-EricNeural',
        'en-US-GuyNeural',
      ],
    },
    categoryAngry: {
      'male': [
        'en-US-RogerNeural',        // Deep resonant bass/baritone
        'en-US-TonyNeural',         // Strong heavy dramatic
        'en-US-SteffanNeural',      // Grounded forceful storyteller
        'en-US-ChristopherNeural',  // Firm stern male
        'en-US-GuyNeural',          // Bold dramatic projection
        'en-GB-RyanNeural',
        'en-AU-WilliamNeural',
      ],
      'female': [
        'en-US-JaneNeural',         // Sharp dramatic emotive
        'en-US-CoraNeural',         // Deeper weighty alto
        'en-US-MichelleNeural',     // Firm authoritative female
        'en-AU-NatashaNeural',
        'en-CA-ClaraNeural',
        'en-US-NancyNeural',
      ],
    },
    categoryWise: {
      'male': [
        'en-US-AndrewNeural',
        'en-US-SteffanNeural',
        'en-US-EricNeural',
        'en-US-ChristopherNeural',
        'en-US-RogerNeural',
        'en-GB-RyanNeural',
      ],
      'female': [
        'en-US-EmmaNeural',
        'en-US-CoraNeural',
        'en-US-MichelleNeural',
        'en-US-NancyNeural',
        'en-US-JennyNeural',
        'en-CA-ClaraNeural',
      ],
    },
    categoryGentle: {
      'female': [
        'en-US-AnaNeural',
        'en-GB-MaisieNeural',
        'en-US-NancyNeural',
        'en-US-CoraNeural',
        'en-US-EmmaNeural',
        'en-US-AshleyNeural',
      ],
      'male': [
        'en-US-BrandonNeural',
        'en-US-JacobNeural',
        'en-US-EricNeural',
        'en-US-BrianNeural',
        'en-US-AndrewNeural',
      ],
    },
    categoryPlayful: {
      'female': [
        'en-GB-MaisieNeural',
        'en-US-AnaNeural',
        'en-US-AmberNeural',
        'en-US-SaraNeural',
        'en-US-AshleyNeural',
        'en-US-JennyNeural',
      ],
      'male': [
        'en-US-JasonNeural',
        'en-US-BrandonNeural',
        'en-US-DavisNeural',
        'en-US-BrianNeural',
        'en-US-JacobNeural',
      ],
    },
    categoryAnimals: {
      'female': [
        'en-GB-MaisieNeural',
        'en-US-AnaNeural',
        'en-US-AmberNeural',
        'en-US-AshleyNeural',
        'en-US-SaraNeural',
        'en-US-JennyNeural',
        'en-US-AvaNeural',
      ],
      'male': [
        'en-US-BrandonNeural',
        'en-US-JasonNeural',
        'en-US-DavisNeural',
        'en-US-BrianNeural',
        'en-US-JacobNeural',
        'en-CA-LiamNeural',
        'en-US-EricNeural',
      ],
    },
    categoryAnimalsTiny: {
      'female': [
        'en-US-AnaNeural',          // Young child voice ideal for tiny mice, bunnies, birds
        'en-GB-MaisieNeural',       // Bright child voice ideal for squirrels, hedgehogs, fairies
        'en-US-AmberNeural',
        'en-US-AshleyNeural',
        'en-US-SaraNeural',
      ],
      'male': [
        'en-US-BrandonNeural',      // Young boy voice ideal for tiny critters & chicks
        'en-US-BrianNeural',
        'en-US-JacobNeural',
        'en-US-JasonNeural',
        'en-US-DavisNeural',
      ],
    },
    categoryAnimalsBig: {
      'male': [
        'en-US-SteffanNeural',      // Warm deep storyteller ideal for bears, whales, dinosaurs
        'en-US-AndrewNeural',
        'en-US-RogerNeural',        // Deep resonant bass for elephants, lions, giants
        'en-US-ChristopherNeural',
        'en-US-TonyNeural',
        'en-GB-RyanNeural',
        'en-AU-WilliamNeural',
      ],
      'female': [
        'en-US-CoraNeural',         // Low warm weighty female for big friendly creatures
        'en-US-MichelleNeural',
        'en-US-EmmaNeural',
        'en-US-JaneNeural',
        'en-AU-NatashaNeural',
        'en-CA-ClaraNeural',
      ],
    },
    categoryAnimalsAquatic: {
      'female': [
        'en-US-AvaNeural',          // Smooth, flowing oceanic warmth
        'en-US-JennyNeural',
        'en-US-SaraNeural',
        'en-US-AnaNeural',
        'en-GB-MaisieNeural',
        'en-US-NancyNeural',
      ],
      'male': [
        'en-US-DavisNeural',
        'en-US-BrandonNeural',
        'en-US-EricNeural',
        'en-US-BrianNeural',
        'en-CA-LiamNeural',
        'en-US-JasonNeural',
      ],
    },
    categoryMagical: {
      'female': [
        'en-GB-MaisieNeural',
        'en-US-AnaNeural',
        'en-US-SaraNeural',
        'en-US-AmberNeural',
        'en-US-AvaNeural',
        'en-US-JennyNeural',
      ],
      'male': [
        'en-US-BrandonNeural',
        'en-US-BrianNeural',
        'en-US-JacobNeural',
        'en-US-DavisNeural',
        'en-GB-RyanNeural',
      ],
    },
    categoryHeroic: {
      'male': [
        'en-US-JasonNeural',
        'en-US-DavisNeural',
        'en-US-BrandonNeural',
        'en-US-GuyNeural',
        'en-CA-LiamNeural',
        'en-US-TonyNeural',
      ],
      'female': [
        'en-US-JennyNeural',
        'en-US-SaraNeural',
        'en-US-AshleyNeural',
        'en-US-AnaNeural',
        'en-GB-MaisieNeural',
        'en-US-AvaNeural',
      ],
    },
    categoryRobot: {
      'male': [
        'en-US-ChristopherNeural',
        'en-US-EricNeural',
        'en-US-JacobNeural',
        'en-US-BrandonNeural',
        'en-AU-WilliamNeural',
      ],
      'female': [
        'en-US-MichelleNeural',
        'en-US-AshleyNeural',
        'en-CA-ClaraNeural',
        'en-US-NancyNeural',
        'en-US-JennyNeural',
      ],
    },
  };

  // Combined pool for backward compatibility
  static const List<String> voicePool50 = [
    ..._maleVoices,
    ..._femaleVoices,
  ];

  // ── PERSISTENT CHARACTER VOICE BOOKING REGISTRY ─────────────────────
  // 1. Once Character X is assigned Voice V, Character X keeps Voice V
  //    for every dialogue across the entire story without exception.
  // 2. Voice V is exclusively BOOKED for Character X: NO OTHER character
  //    in that story can take or share Voice V.
  // 3. Active speaker memory tracks who is speaking so "he said" / "she cried"
  //    reliably resolves to that character's booked voice.
  static final Map<String, String> _characterVoiceCache = {};
  static final Map<String, String> _characterGenderCache = {};
  static final Map<String, String> _characterCategoryCache = {};
  static final Map<String, String> _characterAliasMap = {};
  static final Map<String, String> _lockedNarratorVoice = {};
  static final Map<String, String> _lastActiveSpeaker = {};
  static final Map<String, String> _lastActiveMaleSpeaker = {};
  static final Map<String, String> _lastActiveFemaleSpeaker = {};
  /// Voices already assigned to characters in previous stories of the same parent account
  /// (ordered newest-to-oldest from `public.story_character_voices`) so new stories rotate to unused voices.
  static final List<String> _parentPreviouslyUsedVoices = [];

  /// Non-character stop-words that must never be booked as character names
  static const Set<String> _invalidCharacterTokens = {
    'the', 'and', 'but', 'then', 'once', 'when', 'they', 'there', 'this',
    'that', 'what', 'how', 'why', 'suddenly', 'now', 'look', 'here', 'soon',
    'with', 'at', 'in', 'on', 'to', 'from', 'by', 'for', 'of', 'you', 'your',
    'she', 'her', 'hers', 'he', 'him', 'his', 'it', 'its', 'we', 'us', 'our',
    'them', 'their', 'who', 'which', 'eagerly', 'thought', 'softly', 'warmly',
    'happily', 'joyfully', 'sadly', 'excitedly', 'fearfully', 'gently',
    'loudly', 'quietly', 'quickly', 'slowly', 'bravely', 'kindly', 'narrator',
  };

  /// Clears the voice cache and character bookings (call when starting a new story session)
  static void clearVoiceCache() {
    _characterVoiceCache.clear();
    _characterGenderCache.clear();
    _characterCategoryCache.clear();
    _characterAliasMap.clear();
    _lockedNarratorVoice.clear();
    _lastActiveSpeaker.clear();
    _lastActiveMaleSpeaker.clear();
    _lastActiveFemaleSpeaker.clear();
    debugPrint('🎭 [VoiceRegistry] Cleared all character bookings and voice caches');
  }

  /// Sets the list of voices previously used by this parent account across earlier stories
  /// so new stories avoid reusing those voices.
  static void setParentPreviouslyUsedVoices(List<String> usedVoices) {
    _parentPreviouslyUsedVoices
      ..clear()
      ..addAll(usedVoices.map((v) => v.trim()).where((v) => v.isNotEmpty));
  }

  // Narrator voice options selectable from the user's dashboard / profile
  static const List<String> narratorVoiceOptions = [
    'en-US-AriaNeural',      // Warm professional narrator (female)
    'en-US-RogerNeural',     // Deep professional narrator (male)
    'en-US-JennyNeural',     // Clear, friendly narrator (female)
    'en-US-GuyNeural',       // Classic narrator (male)
  ];

  static final ValueNotifier<String> selectedNarratorVoiceNotifier =
      ValueNotifier<String>('en-US-AriaNeural');

  /// Returns a consistent narrator voice for a given story title.
  /// If a locked voice cast was loaded for this story, ALWAYS returns that locked narrator voice
  /// so previously created stories never change voice when user preferences change later.
  static String getNarratorVoice(String storyTitle) {
    final cleanStory = storyTitle.trim().toLowerCase();
    final locked = _lockedNarratorVoice[cleanStory];
    if (locked != null && locked.isNotEmpty) {
      return locked;
    }
    final userSelected = selectedNarratorVoiceNotifier.value;
    if (userSelected.isNotEmpty && narratorVoiceOptions.contains(userSelected)) {
      return userSelected;
    }
    int hash = 0;
    for (int i = 0; i < storyTitle.length; i++) {
      hash = (hash * 31 + storyTitle.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return narratorVoiceOptions[hash % narratorVoiceOptions.length];
  }

  /// Exports the locked narrator + character voice assignments for a story so they
  /// can be persisted in Supabase (`stories.voice_cast`) and never reassigned.
  static Map<String, dynamic> exportVoiceCast(String storyTitle) {
    final cleanStory = storyTitle.trim().toLowerCase();
    final prefix = '$cleanStory:';
    final narrator = getNarratorVoice(storyTitle);
    final Map<String, String> characters = {};
    final Map<String, String> genders = {};
    final Map<String, String> categories = {};
    final Map<String, String> aliases = {};

    _characterVoiceCache.forEach((key, voice) {
      if (key.startsWith(prefix)) {
        final charKey = key.substring(prefix.length);
        if (charKey.isNotEmpty) characters[charKey] = voice;
      }
    });
    _characterGenderCache.forEach((key, gender) {
      if (key.startsWith(prefix)) {
        final charKey = key.substring(prefix.length);
        if (charKey.isNotEmpty) genders[charKey] = gender;
      }
    });
    _characterCategoryCache.forEach((key, category) {
      if (key.startsWith(prefix)) {
        final charKey = key.substring(prefix.length);
        if (charKey.isNotEmpty) categories[charKey] = category;
      }
    });
    _characterAliasMap.forEach((key, target) {
      if (key.startsWith(prefix)) {
        final aliasKey = key.substring(prefix.length);
        if (aliasKey.isNotEmpty) aliases[aliasKey] = target;
      }
    });

    return {
      'narrator_voice': narrator,
      'characters': characters,
      'genders': genders,
      'categories': categories,
      'aliases': aliases,
    };
  }

  /// Restores a previously saved voice cast from Supabase and locks it for this story
  /// so no new voices are ever reassigned on reopen.
  static void loadSavedVoiceCast(String storyTitle, Map<String, dynamic> voiceCast) {
    final cleanStory = storyTitle.trim().toLowerCase();

    final savedNarrator = voiceCast['narrator_voice']?.toString().trim();
    if (savedNarrator != null && savedNarrator.isNotEmpty) {
      _lockedNarratorVoice[cleanStory] = savedNarrator;
    }

    final rawChars = voiceCast['characters'];
    if (rawChars is Map) {
      rawChars.forEach((k, v) {
        final charKey = k.toString().trim().toLowerCase();
        final voice = v.toString().trim();
        if (charKey.isNotEmpty && voice.isNotEmpty) {
          _characterVoiceCache['$cleanStory:$charKey'] = voice;
        }
      });
    }

    final rawGenders = voiceCast['genders'];
    if (rawGenders is Map) {
      rawGenders.forEach((k, v) {
        final charKey = k.toString().trim().toLowerCase();
        final gender = v.toString().trim().toLowerCase();
        if (charKey.isNotEmpty && (gender == 'male' || gender == 'female')) {
          _characterGenderCache['$cleanStory:$charKey'] = gender;
        }
      });
    }

    final rawCategories = voiceCast['categories'];
    if (rawCategories is Map) {
      rawCategories.forEach((k, v) {
        final charKey = k.toString().trim().toLowerCase();
        final normalizedCat = _normalizeVoiceCategory(v.toString());
        if (charKey.isNotEmpty && normalizedCat != null) {
          _characterCategoryCache['$cleanStory:$charKey'] = normalizedCat;
        }
      });
    }

    final rawAliases = voiceCast['aliases'];
    if (rawAliases is Map) {
      rawAliases.forEach((k, v) {
        final aliasKey = k.toString().trim().toLowerCase();
        final target = v.toString().trim().toLowerCase();
        if (aliasKey.isNotEmpty && target.isNotEmpty) {
          _characterAliasMap['$cleanStory:$aliasKey'] = target;
        }
      });
    }

    // Ensure token aliases exist for multi-word saved character keys
    if (rawChars is Map) {
      rawChars.forEach((k, _) {
        final cleanName = k.toString().trim().toLowerCase();
        final words = cleanName.replaceAll(RegExp(r'[^\w\s]'), '').split(RegExp(r'\s+'));
        for (final w in words) {
          if (!{'the', 'a', 'an', 'little', 'big', 'mr', 'mrs', 'ms', 'dr'}.contains(w) && w.length > 2) {
            _characterAliasMap.putIfAbsent('$cleanStory:$w', () => cleanName);
          }
        }
      });
    }

    debugPrint(
      '🔒 [VoiceRegistry] Restored locked voice cast for "$storyTitle" '
      '(Narrator: ${_lockedNarratorVoice[cleanStory]}, '
      'Characters: ${rawChars is Map ? rawChars.length : 0})',
    );
  }

  static void _collectPageTexts(dynamic item, List<String> out) {
    if (item == null) return;
    if (item is Map) {
      if (item['introduction_pages'] is List) {
        for (final sub in item['introduction_pages']) {
          _collectPageTexts(sub, out);
        }
        return;
      }
      final text = (item['page_text'] ?? item['text'] ?? item['content'])?.toString().trim() ?? '';
      if (text.isNotEmpty) out.add(text);
    } else if (item is List) {
      for (final sub in item) {
        _collectPageTexts(sub, out);
      }
    } else {
      final str = item.toString().trim();
      if (str.isNotEmpty) out.add(str);
    }
  }

  /// Assigns and locks the complete narrator + character voice cast across every
  /// intro page and choice branch of a story so it can be saved once at creation time.
  /// Pass [excludedVoices] (voices used in previous stories of the same parent account)
  /// so this story rotates to fresh, unused Azure Neural Voices.
  static Map<String, dynamic> buildAndLockVoiceCast({
    required String storyTitle,
    required List<dynamic> introductionPages,
    List<Map<String, dynamic>> choices = const [],
    List<dynamic> characters = const [],
    List<String> excludedVoices = const [],
  }) {
    clearVoiceCache();
    setParentPreviouslyUsedVoices(excludedVoices);
    final cleanStory = storyTitle.trim().toLowerCase();
    _lockedNarratorVoice[cleanStory] = getNarratorVoice(storyTitle);

    final List<String> allTexts = [];
    for (final page in introductionPages) {
      _collectPageTexts(page, allTexts);
    }
    for (final choice in choices) {
      final cont = choice['continuation_pages'] ?? choice['continuation'];
      _collectPageTexts(cont, allTexts);
    }

    if (characters.isNotEmpty) {
      registerStoryCharacters(storyTitle, characters);
    }
    if (allTexts.isNotEmpty) {
      // Also scan all pages & branches so any additional speaking characters (e.g. 3rd/4th character)
      // are discovered and locked to their own exclusive voice upfront.
      scanAndRegisterCharactersFromPages(storyTitle, allTexts);
    }

    // Run Agent 1 casting across every page & choice branch so every speaker is booked upfront
    for (final text in allTexts) {
      if (text.isNotEmpty) {
        AgenticAudioDirectorService.directAndBuildSsml(
          pageText: text,
          storyTitle: storyTitle,
        );
      }
    }

    return exportVoiceCast(storyTitle);
  }

  /// Extracts the main protagonist name from the story title.
  /// E.g. "Drake the Little Dragon 🐉" -> "Drake"
  /// "Bella the Butterfly" -> "Bella"
  static String extractProtagonistName(String storyTitle) {
    final cleaned = storyTitle.replaceAll(RegExp(r'[^\w\s]'), '').trim();
    if (cleaned.isEmpty) return 'Hero';
    final words = cleaned.split(RegExp(r'\s+'));
    if (words.isNotEmpty) {
      final first = words[0];
      final lower = first.toLowerCase();
      if (!{'the', 'a', 'an', 'once', 'my', 'our', 'adventures'}.contains(lower)) {
        return first;
      }
      for (int i = 1; i < words.length; i++) {
        final w = words[i];
        final wLower = w.toLowerCase();
        if (!{'adventures', 'adventure', 'tale', 'tales', 'story', 'stories', 'journey', 'quest', 'legend', 'little', 'big', 'brave', 'lost', 'happy', 'secret', 'magic', 'magical', 'of', 'and', 'in', 'at', 'on', 'the', 'a', 'an'}.contains(wLower)) {
          return w;
        }
      }
    }
    return 'Hero';
  }

  // ── GENDER DETECTION ────────────────────────────────────────────────
  // Comprehensive dictionaries of names, fairy-tale characters, titles, and animals
  static const Set<String> _femaleNames = {
    // Classic and Modern Female Names
    'emma', 'olivia', 'ava', 'sophia', 'isabella', 'mia', 'charlotte', 'amelia',
    'harper', 'evelyn', 'luna', 'ella', 'elizabeth', 'sofia', 'emily', 'scarlett',
    'grace', 'lily', 'rose', 'hannah', 'anna', 'claire', 'alice', 'ruby',
    'penny', 'sara', 'sarah', 'jenny', 'nancy', 'monica', 'daisy', 'poppy',
    'aurora', 'ivy', 'hazel', 'violet', 'elsa', 'ariel', 'belle', 'jasmine',
    'rapunzel', 'mulan', 'moana', 'merida', 'tiana', 'pocahontas', 'cinderella',
    'goldilocks', 'gretel', 'snow', 'wendy', 'dorothy', 'tinkerbell', 'chloe',
    'maya', 'zoe', 'zoey', 'rosie', 'willow', 'stella', 'nova', 'mila',
    'elena', 'clara', 'lucy', 'flora', 'fiona', 'polly', 'molly', 'sadie',
    'amber', 'autumn', 'summer', 'sunny', 'iris', 'jade', 'pearl', 'joy',
    'hope', 'faith', 'kinsley', 'paisley', 'piper', 'layla', 'nora', 'penelope',
    'aubrey', 'lydia', 'madelyn', 'audrey', 'eleanor', 'skylar', 'ellie',
    'samantha', 'natalie', 'sophie', 'camila', 'aria', 'avery', 'riley',
    'zelda', 'wanda', 'cleo', 'dora', 'pippa', 'bonnie', 'katie', 'holly',
    'heidi', 'judy', 'betty', 'annie', 'maggie', 'nellie', 'trixie', 'faye',
    'aisha', 'fatima', 'zara', 'sana', 'maryam', 'noor', 'hania', 'ayesha',
    'anaya', 'priya', 'diya', 'meera', 'lina', 'dina', 'rina', 'mina', 'tina', 'gina', 'nina',
    // Female Titles, Roles & Kinship
    'queen', 'princess', 'mother', 'grandmother', 'grandma', 'mama', 'mom',
    'mommy', 'sister', 'aunt', 'auntie', 'witch', 'fairy', 'mermaid', 'lady',
    'duchess', 'baroness', 'countess', 'miss', 'mrs', 'ms', 'madam', 'girl',
    'daughter', 'wife', 'she', 'female', 'female_lead', 'heroine', 'empress',
    'goddess', 'lioness', 'tigress', 'niece', 'nun', 'bride', 'damsel',
  };

  static const Set<String> _maleNames = {
    // Classic and Modern Male Names
    'james', 'john', 'robert', 'michael', 'william', 'david', 'richard', 'joseph',
    'thomas', 'charles', 'daniel', 'matthew', 'anthony', 'mark', 'donald', 'steven',
    'andrew', 'joshua', 'jack', 'oliver', 'henry', 'george', 'oscar', 'leo',
    'max', 'sam', 'sammy', 'ben', 'charlie', 'jake', 'luke', 'ethan', 'noah',
    'drake', 'finn', 'eric', 'ryan', 'brian', 'jason', 'guy', 'roger', 'tony',
    'hansel', 'robin', 'peter', 'hook', 'beast', 'aladdin', 'hercules', 'arthur',
    'milo', 'theo', 'toby', 'felix', 'jasper', 'mason', 'logan', 'carter',
    'caleb', 'owen', 'eli', 'ezra', 'gabriel', 'julian', 'levi', 'isaac',
    'aaron', 'adam', 'wyatt', 'jayden', 'dylan', 'grayson', 'miles', 'zane',
    'cole', 'dexter', 'barney', 'barnaby', 'pip', 'rusty', 'chester', 'buster',
    'otis', 'gus', 'archie', 'teddy', 'rowan', 'casper', 'bruno', 'hugo',
    'victor', 'hector', 'rufus', 'titus', 'bruce', 'clark', 'bram',
    'barty', 'percy', 'neville', 'ron', 'harry', 'draco', 'tarzan', 'mowgli',
    'ali', 'gio', 'giovanni', 'omar', 'amir', 'zaid', 'zayn', 'bilal', 'hassan',
    'hussein', 'umer', 'usman', 'hamza', 'rayyan', 'ayaan', 'kian', 'kai',
    'enzo', 'luca', 'mateo', 'marco', 'nico', 'diego', 'carlos', 'luis',
    'rohan', 'aarav', 'arjun', 'dev', 'ravi', 'zack', 'zayd',
    // Male Titles, Roles & Kinship
    'king', 'prince', 'father', 'grandfather', 'grandpa', 'papa', 'dad',
    'daddy', 'brother', 'uncle', 'wizard', 'knight', 'dragon', 'giant',
    'pirate', 'mr', 'mister', 'sir', 'lord', 'duke', 'baron', 'count',
    'boy', 'son', 'husband', 'he', 'male', 'male_lead', 'hero', 'emperor',
    'god', 'lion', 'tiger', 'bear', 'wolf', 'monk', 'nephew', 'groom',
  };

  /// Detects character gender with multi-tiered intelligence:
  /// 1. Explicit markers ('female', 'male')
  /// 2. Multi-word token dictionary matching ("Penny the parrot" -> female)
  /// 3. Gendered titles and honorifics ("Papa Bear" -> male, "Queen Elsa" -> female)
  /// 4. Contextual pronoun co-occurrence in the story text
  /// 5. Morphological and phonetic name ending heuristics
  static String _detectGender(String characterName, String contextText) {
    final clean = characterName.trim().toLowerCase();
    final words = clean.replaceAll(RegExp(r'[^\w\s]'), '').split(RegExp(r'\s+'));

    // 1. Explicit gender markers with boundary matching
    if (RegExp(r'\b(female|she|her|hers|girl|woman|lady|mother|mom|sister|queen|princess|heroine)\b').hasMatch(clean)) {
      debugPrint('🚻 [GenderDetector] "$characterName" → FEMALE (explicit marker)');
      return 'female';
    }
    if (RegExp(r'\b(male|he|him|his|boy|man|gentleman|father|dad|brother|king|prince|hero)\b').hasMatch(clean)) {
      debugPrint('🚻 [GenderDetector] "$characterName" → MALE (explicit marker)');
      return 'male';
    }

    // 2. Tokenized word-by-word dictionary matching
    for (final word in words) {
      if (_femaleNames.contains(word)) {
        debugPrint('🚻 [GenderDetector] "$characterName" → FEMALE (matched token: "$word")');
        return 'female';
      }
      if (_maleNames.contains(word)) {
        debugPrint('🚻 [GenderDetector] "$characterName" → MALE (matched token: "$word")');
        return 'male';
      }
    }

    // 3. Gendered titles & honorifics check anywhere in the character name
    const femaleTitlePattern = r'\b(mrs|ms|miss|lady|queen|princess|duchess|madam|mother|mom|mommy|mama|grandma|grandmother|aunt|auntie|sister|girl|daughter|witch|fairy|mermaid|lioness|tigress|heroine)\b';
    const maleTitlePattern = r'\b(mr|mister|sir|lord|king|prince|duke|father|dad|daddy|papa|grandpa|grandfather|uncle|brother|boy|son|wizard|knight|giant|pirate|emperor|hero)\b';

    if (RegExp(femaleTitlePattern, caseSensitive: false).hasMatch(clean)) {
      debugPrint('🚻 [GenderDetector] "$characterName" → FEMALE (title match)');
      return 'female';
    }
    if (RegExp(maleTitlePattern, caseSensitive: false).hasMatch(clean)) {
      debugPrint('🚻 [GenderDetector] "$characterName" → MALE (title match)');
      return 'male';
    }

    // 4. Contextual pronoun proximity analysis in the story text
    final ctx = contextText.toLowerCase();
    if (ctx.isNotEmpty) {
      final nameIdx = ctx.indexOf(clean);
      final searchArea = (nameIdx != -1)
          ? ctx.substring((nameIdx - 100).clamp(0, ctx.length), (nameIdx + clean.length + 120).clamp(0, ctx.length))
          : ctx;

      final femaleHits = RegExp(r'\b(she|her|hers|herself)\b').allMatches(searchArea).length;
      final maleHits = RegExp(r'\b(he|him|his|himself)\b').allMatches(searchArea).length;

      if (femaleHits > maleHits) {
        debugPrint('🚻 [GenderDetector] "$characterName" → FEMALE (pronoun context: $femaleHits female vs $maleHits male)');
        return 'female';
      }
      if (maleHits > femaleHits) {
        debugPrint('🚻 [GenderDetector] "$characterName" → MALE (pronoun context: $maleHits male vs $femaleHits female)');
        return 'male';
      }
    }

    // 5. Morphological & phonetic suffix heuristics on the primary name word
    final firstName = words.isNotEmpty ? words.first : clean;
    // Feminine suffixes (-a, -ia, -ella, -ina, -ette, -elle, -rose, -anne, -lyn)
    if (firstName.endsWith('a') || firstName.endsWith('ia') || firstName.endsWith('ella') ||
        firstName.endsWith('elle') || firstName.endsWith('ina') || firstName.endsWith('ette') ||
        firstName.endsWith('rose') || firstName.endsWith('anne') || firstName.endsWith('lyn')) {
      debugPrint('🚻 [GenderDetector] "$characterName" → FEMALE (phonetic suffix)');
      return 'female';
    }
    // Masculine suffixes (-o, -us, -er, -or, -on, -an, -en, -son, -ton, -ck)
    // NOTE: 'el' removed so animals like 'squirrel' are not forced to male!
    if (firstName.endsWith('o') || firstName.endsWith('us') || firstName.endsWith('er') ||
        firstName.endsWith('or') || firstName.endsWith('son') || firstName.endsWith('ton') ||
        firstName.endsWith('ck')) {
      debugPrint('🚻 [GenderDetector] "$characterName" → MALE (phonetic suffix)');
      return 'male';
    }

    debugPrint('🚻 [GenderDetector] "$characterName" → MALE (default fallback)');
    return 'male';
  }

  /// Returns the registered or detected gender for a character ('male' or 'female')
  /// Once determined for a character in a story, it is cached in `_characterGenderCache`
  /// so the character's gender can NEVER flip on a later page.
  static String getCharacterGender(String storyTitle, String characterName, {String contextText = ''}) {
    final String cleanStory = storyTitle.trim().toLowerCase();
    String cleanChar = _resolveCanonicalCharacterKey(cleanStory, characterName);
    final cacheKey = '$cleanStory:$cleanChar';
    if (_characterGenderCache.containsKey(cacheKey)) {
      return _characterGenderCache[cacheKey]!;
    }
    final detected = _detectGender(cleanChar, contextText);
    _characterGenderCache[cacheKey] = detected;
    return detected;
  }

  /// Resolves any raw speaker string (e.g. "Luna", "little Luna", "Ali", "Gio")
  /// to its canonical lowercase character key in `_characterVoiceCache` / `_characterAliasMap`.
  static String _resolveCanonicalCharacterKey(String cleanStory, String rawSpeaker) {
    String cleanChar = rawSpeaker
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'^(?:the|a|an|little|old|wise|friendly|brave|kind|young|happy|sad|out|back)\s+'), '')
        .trim();
    if (cleanChar.isEmpty) {
      cleanChar = rawSpeaker.trim().toLowerCase();
    }
    final aliasKey = '$cleanStory:$cleanChar';
    if (_characterAliasMap.containsKey(aliasKey)) {
      return _characterAliasMap[aliasKey]!;
    }
    if (_characterVoiceCache.containsKey(aliasKey)) {
      return cleanChar;
    }
    final tokens = cleanChar.replaceAll(RegExp(r'[^\w\s]'), '').split(RegExp(r'\s+'));
    for (final t in tokens) {
      if (t.length >= 2 && _characterAliasMap.containsKey('$cleanStory:$t')) {
        return _characterAliasMap['$cleanStory:$t']!;
      }
      if (t.length >= 2 && _characterVoiceCache.containsKey('$cleanStory:$t')) {
        return t;
      }
    }
    return cleanChar;
  }

  /// Normalizes an explicit category string to one of the supported archetypes.
  static String? _normalizeVoiceCategory(String? raw) {
    if (raw == null) return null;
    final clean = raw.trim().toLowerCase();
    if (clean.isEmpty) return null;
    if (clean == categoryAnimalsTiny || RegExp(r'animals?_?(?:tiny|small|bird|critter|insect)').hasMatch(clean)) {
      return categoryAnimalsTiny;
    }
    if (clean == categoryAnimalsBig || RegExp(r'animals?_?(?:big|large|giant|beast|heavy|dino)').hasMatch(clean)) {
      return categoryAnimalsBig;
    }
    if (clean == categoryAnimalsAquatic || RegExp(r'animals?_?(?:aquatic|sea|ocean|water|marine|fish)').hasMatch(clean)) {
      return categoryAnimalsAquatic;
    }
    if (clean == categoryAnimals || RegExp(r'\banimals?\b|critter|creature|wildlife').hasMatch(clean)) {
      return categoryAnimals;
    }
    if (clean == categoryAngry || RegExp(r'angry|fierce|grump|villain|bully|mad|furious').hasMatch(clean)) {
      return categoryAngry;
    }
    if (clean == categoryWise || RegExp(r'wise|elder|mentor|royal|old|professor').hasMatch(clean)) {
      return categoryWise;
    }
    if (clean == categoryRobot || RegExp(r'robot|bot|clockwork|android|mech').hasMatch(clean)) {
      return categoryRobot;
    }
    if (clean == categoryMagical || RegExp(r'magic|magical|fairy|sprite|elf|unicorn|enchant').hasMatch(clean)) {
      return categoryMagical;
    }
    if (clean == categoryHeroic || RegExp(r'hero|heroic|knight|captain|astronaut|explorer').hasMatch(clean)) {
      return categoryHeroic;
    }
    if (clean == categoryGentle || RegExp(r'gentle|shy|timid|sweet|calm|soft').hasMatch(clean)) {
      return categoryGentle;
    }
    if (clean == categoryPlayful || RegExp(r'playful|silly|funny|cheerful|curious|energetic').hasMatch(clean)) {
      return categoryPlayful;
    }
    if (clean == categoryChild || RegExp(r'child|kid|young|youth|cub|default').hasMatch(clean)) {
      return categoryChild;
    }
    return null;
  }

  /// Classifies an animal creature phrase into an Animal sub-category (`animals_tiny`, `animals_big`,
  /// `animals_aquatic`, or general `animals`) so different creatures sound distinct.
  static String? _classifyAnimalSubcategory(String source) {
    if (source.isEmpty) return null;
    if (RegExp(r'\b(dolphin|otter|octopus|seal|seahorse|crab|starfish|fish|clownfish|goldfish|penguin|turtle|tortoise|duck|duckling|frog|toad|walrus|narwhal|jellyfish|lobster|whale\s*calf)\b').hasMatch(source)) {
      return categoryAnimalsAquatic;
    }
    if (RegExp(r'\b(bear|lion|elephant|whale|dino|dinosaur|brontosaurus|trex|t-rex|triceratops|gorilla|hippo|hippopotamus|badger|tiger|moose|mammoth|crocodile|alligator|rhino|buffalo|wolf|dragon|shark)\b').hasMatch(source)) {
      return categoryAnimalsBig;
    }
    if (RegExp(r'\b(mouse|mice|dormouse|squirrel|bunny|rabbit|hare|hedgehog|chipmunk|hamster|robin|sparrow|parrot|bird|songbird|owl|chick|duckling|butterfly|firefly|bee|ladybug|cricket|caterpillar|snail|puppy|pup|kitten|kitty|lamb|fawn|bat)\b').hasMatch(source)) {
      return categoryAnimalsTiny;
    }
    if (RegExp(r'\b(animal|animals|critter|creature|pet|cub|fox|koala|cat|dog|pony|horse|deer|stag|monkey|panda|raccoon|donkey|goat|sheep|cow|pig|beaver|sloth|llama|alpaca|kangaroo|cheetah|leopard)\b').hasMatch(source)) {
      return categoryAnimals;
    }
    return null;
  }

  /// Classifies a character into a vocal archetype (`angry`, `wise`, `animals_*`, `robot`,
  /// `magical`, `gentle`, `playful`, `heroic`, or default `child`) using explicit tags,
  /// character metadata (`personality`, `species`), and nearby story context.
  static String detectCharacterCategory(
    String characterName, {
    String traitText = '',
    String contextText = '',
    String? explicitCategory,
  }) {
    final traitClean = '${characterName.trim()} ${traitText.trim()}'.toLowerCase();
    String nearbyContext = '';
    if (contextText.isNotEmpty && characterName.trim().isNotEmpty) {
      final ctxLower = contextText.toLowerCase();
      final nameClean = characterName.trim().toLowerCase();
      final idx = ctxLower.indexOf(nameClean);
      if (idx != -1) {
        nearbyContext = ctxLower.substring(
          (idx - 45).clamp(0, ctxLower.length),
          (idx + nameClean.length + 75).clamp(0, ctxLower.length),
        );
      }
    }

    final explicit = _normalizeVoiceCategory(explicitCategory);
    if (explicit != null) {
      // If caller gave broad 'animals', refine to tiny/big/aquatic when species cues appear
      if (explicit == categoryAnimals) {
        return _classifyAnimalSubcategory(traitClean) ??
            _classifyAnimalSubcategory(nearbyContext) ??
            categoryAnimals;
      }
      return explicit;
    }

    String? classifyText(String source) {
      if (source.isEmpty) return null;
      // 1. Angry / fierce / grumpy villains take priority so antagonists always get deep voices
      if (RegExp(r'\b(angry|angrily|furious|rage|grumpy|grouchy|cranky|fierce|ferocious|mean|villain|bully|wicked|cruel|greedy|selfish|bossy|huffy|snarled|snarl|growled|growl|roared|roar|scowled|scowl|stomped|stomp|glared|glare|snapped|hissed|grumbled|scolded|ogre|troll|monster|goblin|bandit|giant|witch)\b').hasMatch(source)) {
        return categoryAngry;
      }
      // 2. Wise / elder / mentor / professor figures
      if (RegExp(r'\b(wise|wisdom|elder|elderly|ancient|grandpa|grandfather|grandma|grandmother|papa|mama|father|mother|king|queen|wizard|sorcerer|mage|sage|mentor|teacher|professor|scholar|librarian|old)\b').hasMatch(source)) {
        return categoryWise;
      }
      // 3. Animals category + specialized animal sub-categories (tiny critters, big beasts, ocean/river)
      final animalCat = _classifyAnimalSubcategory(source);
      if (animalCat != null) {
        return animalCat;
      }
      // 4. Clockwork / robot characters
      if (RegExp(r'\b(robot|bot|beep|beep-7|android|clockwork|mech|cyborg|gizmo)\b').hasMatch(source)) {
        return categoryRobot;
      }
      // 5. Magical beings (fairies, sprites, elves, unicorns, mermaids)
      if (RegExp(r'\b(fairy|sprite|pixie|elf|unicorn|mermaid|genie|starlight|enchanted|magic|magical)\b').hasMatch(source)) {
        return categoryMagical;
      }
      // 6. Gentle / shy / sweet characters
      if (RegExp(r'\b(shy|timid|gentle|soft|softly|sweet|kind|kindly|quiet|quietly|caring|tender|calm|delicate|meek|nervous|bashful|peaceful)\b').hasMatch(source)) {
        return categoryGentle;
      }
      // 7. Playful / silly / curious characters
      if (RegExp(r'\b(playful|silly|funny|jolly|bouncy|mischievous|cheeky|giggly|merry|witty|energetic|curious|clever|bubbly|zippy|peppy)\b').hasMatch(source)) {
        return categoryPlayful;
      }
      // 8. Heroic captains / knights / astronauts / explorers
      if (RegExp(r'\b(knight|astronaut|captain|explorer|princess|prince|guardian|lieutenant|admiral|pirate)\b').hasMatch(source)) {
        return categoryHeroic;
      }
      return null;
    }

    return classifyText(traitClean) ?? classifyText(nearbyContext) ?? categoryChild;
  }

  /// Returns the locked or inferred voice category for a character within a story.
  static String getCharacterCategory(
    String storyTitle,
    String characterName, {
    String traitText = '',
    String contextText = '',
    String? explicitCategory,
  }) {
    final cleanStory = storyTitle.trim().toLowerCase();
    final cleanChar = _resolveCanonicalCharacterKey(cleanStory, characterName);
    final cacheKey = '$cleanStory:$cleanChar';
    if (explicitCategory == null && _characterCategoryCache.containsKey(cacheKey)) {
      return _characterCategoryCache[cacheKey]!;
    }
    final combinedContext = contextText.isNotEmpty ? contextText : storyTitle;
    final detected = detectCharacterCategory(
      characterName,
      traitText: traitText,
      contextText: combinedContext,
      explicitCategory: explicitCategory,
    );
    _characterCategoryCache[cacheKey] = detected;
    return detected;
  }

  /// Registers the story characters with explicit gender, voice category, and assigns each character
  /// their own exclusive neural voice matching their gender and vocal archetype.
  static void registerStoryCharacters(String storyTitle, List<dynamic> characters) {
    final cleanStory = storyTitle.trim().toLowerCase();
    final narratorVoice = getNarratorVoice(storyTitle);

    print('\n=================================================================');
    print('🎭 [AzureTtsService] Explicit Character Casting for "$storyTitle"');
    print('🎙️ Narrator Voice: $narratorVoice');

    for (final char in characters) {
      if (char is! Map) continue;
      final rawName = char['name']?.toString().trim() ?? '';
      if (rawName.isEmpty) continue;

      final rawGender = char['gender']?.toString().toLowerCase().trim() ?? '';
      final String gender = (rawGender.contains('female') || rawGender == 'f' || rawGender == 'girl' || rawGender == 'woman')
          ? 'female'
          : 'male';

      final cleanName = rawName.toLowerCase();
      _characterGenderCache['$cleanStory:$cleanName'] = gender;

      final explicitCategory = (char['voice_category'] ?? char['category'])?.toString().trim();
      final traitText = [
        char['personality']?.toString() ?? '',
        char['species']?.toString() ?? '',
        char['role']?.toString() ?? '',
      ].where((s) => s.trim().isNotEmpty).join(' ');

      final category = detectCharacterCategory(
        rawName,
        traitText: traitText,
        contextText: storyTitle,
        explicitCategory: explicitCategory,
      );
      _characterCategoryCache['$cleanStory:$cleanName'] = category;

      // Extract tokens to build alias mappings:
      // e.g. "Marmalade the Mouse" -> "marmalade", "mouse", "marmalade mouse"
      final words = cleanName.replaceAll(RegExp(r'[^\w\s]'), '').split(RegExp(r'\s+'));
      for (final w in words) {
        if (!{'the', 'a', 'an', 'little', 'big', 'mr', 'mrs', 'ms', 'dr'}.contains(w) && w.length > 2) {
          _characterAliasMap['$cleanStory:$w'] = cleanName;
        }
      }

      // Book an exclusive voice for this character based on exact gender and category
      final voice = getCharacterVoice(
        storyTitle,
        rawName,
        explicitGender: gender,
        explicitCategory: category,
        traitText: traitText,
        contextText: storyTitle,
      );
      print('   -> Character: "$rawName" | Category: $category | Gender: $gender | Assigned Voice: $voice (${gender == 'female' ? 'Female Neural' : 'Male Neural'})');
    }
    print('=================================================================\n');
  }

  /// Scans story pages to detect character cast and genders if explicit characters list is not provided
  static void scanAndRegisterCharactersFromPages(String storyTitle, List<dynamic> pages) {
    if (pages.isEmpty) return;
    final List<Map<String, String>> discovered = [];
    final Set<String> seenNames = {};

    final buffer = StringBuffer();
    for (int i = 0; i < pages.length; i++) {
      final p = pages[i];
      if (p is Map) {
        buffer.write(' ${p['page_text'] ?? p['text'] ?? ''}');
      } else {
        buffer.write(' $p');
      }
    }
    final fullText = buffer.toString();

    // Look for explicit casting annotations like "Name the Animal (male/female)" or "Name (male/female)"
    final explicitGenderRegex = RegExp(
      r'\b([A-Z][a-z]+(?:\s+[a-z]+)?(?:\s+[A-Z][a-z]+)?)\s*\((male|female)\)',
      caseSensitive: false,
    );
    for (final m in explicitGenderRegex.allMatches(fullText)) {
      final name = m.group(1)!.trim();
      final gender = m.group(2)!.toLowerCase().trim();
      if (!seenNames.contains(name.toLowerCase())) {
        seenNames.add(name.toLowerCase());
        discovered.add({'name': name, 'gender': gender});
      }
    }

    // Look for dialogue attributions like "shouted Barnaby Bear", "whispered Sunny", "cheered Gio"
    const verbs =
        'said|asked|called|yelled|shouted|sighed|replied|cried|whispered|exclaimed|'
        'muttered|laughed|sobbed|begged|warned|promised|wondered|murmured|giggled|'
        'gasped|cheered|roared|groaned|chattered|squeaked|smiled|announced|beamed|'
        'breathed|urged|reassured|chimed|piped|growled|hooted|chirped|barked|meowed|'
        'purred|snickered|huffed|declared|pleaded|panted';
    final attributionRegex = RegExp(
      '(?:$verbs)(?:\\s+(?:out|back|up|softly|loudly|gently|warmly|happily|joyfully|sadly|excitedly|fearfully))?\\s+([A-Z][a-z]+(?:\\s+(?:the\\s+)?[A-Z][a-z]+)?)|'
      '([A-Z][a-z]+(?:\\s+(?:the\\s+)?[A-Z][a-z]+)?)\\s+(?:$verbs)',
      caseSensitive: true,
    );
    const nonNames = {
      'The', 'And', 'But', 'Then', 'Once', 'When', 'They', 'There', 'This',
      'That', 'What', 'How', 'Why', 'Suddenly', 'Look', 'Here', 'Soon', 'With', 'At', 'In',
    };

    for (final m in attributionRegex.allMatches(fullText)) {
      final raw = m.group(1) ?? m.group(2);
      if (raw != null) {
        final clean = raw.trim();
        final firstWord = clean.split(' ').first;
        final canonical = _resolveCanonicalCharacterKey(storyTitle.trim().toLowerCase(), clean);
        if (!nonNames.contains(firstWord) &&
            !_invalidCharacterTokens.contains(canonical) &&
            !_invalidCharacterTokens.contains(firstWord.toLowerCase()) &&
            clean.length >= 2 &&
            !seenNames.contains(canonical) &&
            !_characterVoiceCache.containsKey('${storyTitle.trim().toLowerCase()}:$canonical')) {
          seenNames.add(canonical);
          final gender = _detectGender(clean, fullText);
          discovered.add({'name': clean, 'gender': gender});
        }
      }
    }

    if (discovered.isNotEmpty) {
      registerStoryCharacters(storyTitle, discovered);
    }
  }

  /// Returns a consistent, gender- and category-matched voice for a specific character.
  /// EXCLUSIVE 1-TO-1 BOOKING:
  /// 1. Once Character X is assigned Voice V, Character X keeps Voice V forever in this story.
  /// 2. Voice V is BOOKED for Character X: No other character in this story can use Voice V.
  /// 3. Male characters STRICTLY receive a male neural voice; female characters STRICTLY receive a female neural voice.
  /// 4. Voices are chosen from the character's category pool (e.g. deep voice for `angry`, child/youthful by default).
  static String getCharacterVoice(
    String storyTitle,
    String characterName, {
    String contextText = '',
    String? explicitGender,
    String? explicitCategory,
    String traitText = '',
  }) {
    final String cleanStory = storyTitle.trim().toLowerCase();
    final String cleanChar = _resolveCanonicalCharacterKey(cleanStory, characterName);
    final String cacheKey = '$cleanStory:$cleanChar';

    // 1. Cache HIT: Return previously booked voice immediately (LOCKED forever for this character)
    if (_characterVoiceCache.containsKey(cacheKey)) {
      final cachedVoice = _characterVoiceCache[cacheKey]!;
      debugPrint('🎭 [VoiceBooking] REUSING locked voice for "$characterName" ($cleanChar) → $cachedVoice');
      return cachedVoice;
    }

    // 2. Determine character gender: male or female
    String gender;
    if (explicitGender != null && explicitGender.isNotEmpty) {
      gender = explicitGender.toLowerCase().contains('female') ? 'female' : 'male';
    } else if (_characterGenderCache.containsKey(cacheKey)) {
      gender = _characterGenderCache[cacheKey]!;
    } else {
      gender = _detectGender(characterName, contextText);
    }
    _characterGenderCache[cacheKey] = gender;

    // 2b. Determine character archetype category (angry -> deep, else child-first by default)
    final String category = getCharacterCategory(
      storyTitle,
      characterName,
      traitText: traitText,
      contextText: contextText,
      explicitCategory: explicitCategory,
    );

    final fallbackPool = (gender == 'female') ? _femaleVoices : _maleVoices;
    final categoryPool = _categorizedVoices[category]?[gender] ?? fallbackPool;
    // Build prioritized search list: category-appropriate voices first, then full gender pool
    final List<String> pool = [
      ...categoryPool,
      ...fallbackPool.where((v) => !categoryPool.contains(v)),
    ];
    final narratorVoice = getNarratorVoice(storyTitle);

    // 3. Collect ALL voices already booked in this story by OTHER characters or the narrator
    final Set<String> bookedVoicesInStory = {narratorVoice};
    _characterVoiceCache.forEach((key, voice) {
      if (key.startsWith('$cleanStory:')) {
        bookedVoicesInStory.add(voice);
      }
    });

    // 4. First priority: Find an unbooked voice in the category-first pool that was NOT used
    //    in previous stories for this parent account (_parentPreviouslyUsedVoices).
    String? exclusiveVoice;
    for (final candidate in pool) {
      if (!bookedVoicesInStory.contains(candidate) &&
          !_parentPreviouslyUsedVoices.contains(candidate)) {
        exclusiveVoice = candidate;
        break;
      }
    }

    // 4b. Second priority (if parent has used those voices across many stories):
    //     Prefer an unbooked voice from the category pool first, picking the one used LONGEST ago.
    if (exclusiveVoice == null) {
      int oldestIndex = -1;
      for (final candidate in categoryPool) {
        if (!bookedVoicesInStory.contains(candidate)) {
          final usedIdx = _parentPreviouslyUsedVoices.indexOf(candidate);
          if (usedIdx > oldestIndex) {
            oldestIndex = usedIdx;
            exclusiveVoice = candidate;
          } else {
            exclusiveVoice ??= candidate;
          }
        }
      }
    }
    if (exclusiveVoice == null) {
      int oldestIndex = -1;
      for (final candidate in pool) {
        if (!bookedVoicesInStory.contains(candidate)) {
          final usedIdx = _parentPreviouslyUsedVoices.indexOf(candidate);
          if (usedIdx > oldestIndex) {
            oldestIndex = usedIdx;
            exclusiveVoice = candidate;
          } else {
            exclusiveVoice ??= candidate;
          }
        }
      }
    }

    // If all voices in pool are booked in this single story, pick deterministically without colliding with narrator
    if (exclusiveVoice == null) {
      int hash = 5381;
      for (int i = 0; i < cleanChar.length; i++) {
        hash = ((hash << 5) + hash) + cleanChar.codeUnitAt(i);
      }
      int index = hash.abs() % pool.length;
      if (pool[index] == narratorVoice) {
        index = (index + 1) % pool.length;
      }
      exclusiveVoice = pool[index];
    }

    // 5. Exclusively BOOK and LOCK this voice for this character and all its token aliases
    _characterVoiceCache[cacheKey] = exclusiveVoice;
    final rawLow = characterName.trim().toLowerCase();
    _characterVoiceCache['$cleanStory:$rawLow'] = exclusiveVoice;
    _characterCategoryCache['$cleanStory:$rawLow'] = category;
    _characterAliasMap.putIfAbsent('$cleanStory:$cleanChar', () => cleanChar);
    _characterAliasMap.putIfAbsent('$cleanStory:$rawLow', () => cleanChar);
    final words = cleanChar.replaceAll(RegExp(r'[^\w\s]'), '').split(RegExp(r'\s+'));
    for (final w in words) {
      if (!{'the', 'a', 'an', 'little', 'big', 'mr', 'mrs', 'ms', 'dr'}.contains(w) && w.length >= 2) {
        _characterAliasMap.putIfAbsent('$cleanStory:$w', () => cleanChar);
      }
    }
    debugPrint('🔒 [VoiceBooking] BOOKED & LOCKED EXCLUSIVELY: "$characterName" ($cleanChar, $gender, category=$category) → $exclusiveVoice');

    return exclusiveVoice;
  }

  /// Extracts speaker name and gender from text surrounding a quote.
  /// Strictly inspects the immediate post-quote attribution clause first (e.g. "replied Luna",
  /// "sighed the hedgehog"), then the immediate pre-quote clause (e.g. "Leo whispered,")
  /// without bleeding across adjacent sentences or earlier quotes on the same page.
  static String detectSpeakerName(
    String fullPageText,
    String quoteText, {
    String storyTitle = '',
    int? quoteStart,
    int? quoteEnd,
  }) {
    final String cleanStory = storyTitle.trim().toLowerCase();
    final int quoteIdx = quoteStart ?? fullPageText.indexOf(quoteText);
    final int qEnd = quoteEnd ?? (quoteIdx != -1 ? quoteIdx + quoteText.length : -1);

    String postClause = '';
    String preClause = '';
    if (quoteIdx != -1 && qEnd != -1) {
      final String afterRaw = fullPageText.substring(qEnd);
      // Stop at the end of the attribution sentence or the start of the next quote
      final postEndMatch = RegExp(r'[.!?]|["\u201C\u2018]|\s\x27').firstMatch(afterRaw);
      postClause = postEndMatch != null
          ? afterRaw.substring(0, postEndMatch.end).trim()
          : afterRaw.substring(0, afterRaw.length.clamp(0, 65)).trim();

      final String beforeRaw = fullPageText.substring(0, quoteIdx);
      // Only take text after the previous sentence boundary or closing quote
      final parts = beforeRaw.split(RegExp(r'[.!?]["\u201D\u2019\x27]?|\s+["\u201D\u2019\x27]\s+'));
      preClause = parts.isNotEmpty ? parts.last.trim() : beforeRaw.trim();
    } else {
      postClause = fullPageText;
    }

    const verbs =
        'said|asked|called|yelled|shouted|sighed|replied|cried|whispered|exclaimed|'
        'muttered|laughed|sobbed|begged|warned|promised|wondered|murmured|giggled|'
        'gasped|cheered|roared|groaned|chattered|squeaked|smiled|announced|beamed|'
        'breathed|urged|reassured|counseled|counselled|chimed|piped|growled|hooted|'
        'crowed|tweeted|chirped|barked|meowed|purred|snickered|huffed|declared|pleaded|panted';
    const nonNames = {
      'The', 'And', 'But', 'Then', 'Once', 'When', 'They', 'There', 'This',
      'That', 'What', 'How', 'Why', 'Suddenly', 'Now', 'Look', 'Here', 'Soon', 'With', 'At', 'In',
    };

    String resolveAlias(String rawCandidate) {
      return _resolveCanonicalCharacterKey(cleanStory, rawCandidate);
    }

    String? matchSpeakerInClause(String clause) {
      if (clause.isEmpty) return null;

      // 1. FIRST: Explicit speech verb + Capitalized Speaker Name ("replied Luna", "cheered Ali", "shouted back Gio", "sighed the hedgehog")
      final namedRegex = RegExp(
        '(?:$verbs)(?:\\s+(?:out|back|up|softly|loudly|gently|warmly|happily|joyfully|sadly|excitedly|fearfully))?\\s+(?:the\\s+(?:little\\s+|old\\s+|wise\\s+|friendly\\s+)?)?([A-Z][a-zA-Z]{1,}(?:\\s+(?:the\\s+)?[A-Z][a-zA-Z]+)?)|'
        '(?:$verbs)\\s+the\\s+(?:little\\s+|old\\s+|wise\\s+|friendly\\s+)?([a-z]{3,})|'
        '([A-Z][a-zA-Z]{1,}(?:\\s+(?:the\\s+)?[A-Z][a-zA-Z]+)?)\\s+(?:$verbs)',
        caseSensitive: true,
      );
      final namedMatch = namedRegex.firstMatch(clause);
      if (namedMatch != null) {
        final candidate = (namedMatch.group(1) ?? namedMatch.group(2) ?? namedMatch.group(3))?.trim();
        if (candidate != null &&
            !nonNames.contains(candidate.split(' ').first) &&
            !_invalidCharacterTokens.contains(candidate.toLowerCase()) &&
            !_invalidCharacterTokens.contains(candidate.split(' ').first.toLowerCase())) {
          return resolveAlias(candidate);
        }
      }

      // 2. Registered character name/alias appearing inside THIS immediate clause (closest to start of clause wins)
      String? closestAliasTarget;
      int closestIdx = 999999;
      for (final entry in _characterAliasMap.entries) {
        if (entry.key.startsWith('$cleanStory:')) {
          final token = entry.key.substring(cleanStory.length + 1);
          if (token.length > 2) {
            final m = RegExp('\\b${RegExp.escape(token)}\\b', caseSensitive: false).firstMatch(clause);
            if (m != null && m.start < closestIdx) {
              closestIdx = m.start;
              closestAliasTarget = entry.value;
            }
          }
        }
      }
      if (closestAliasTarget != null) {
        return closestAliasTarget;
      }

      // 3. Pronoun attribution in THIS clause: "he said", "she replied"
      final pronounRegex = RegExp(
        '\\b(?:$verbs)\\s+(he|she)\\b|\\b(he|she)\\s+(?:$verbs)\\b',
        caseSensitive: false,
      );
      final pronounMatch = pronounRegex.firstMatch(clause);
      if (pronounMatch != null) {
        final pronoun = (pronounMatch.group(1) ?? pronounMatch.group(2))!.toLowerCase();
        return _resolvePronounSpeaker(cleanStory, pronoun, fullPageText, storyTitle);
      }

      // 4. Any registered character name in this clause
      final registeredNames = _getRegisteredCharactersInStory(cleanStory);
      for (final charName in registeredNames) {
        if (RegExp('\\b${RegExp.escape(charName)}\\b', caseSensitive: false).hasMatch(clause)) {
          return charName;
        }
      }

      // 5. Any capitalized proper noun in this clause (only if not a stopword/adverb, and only if no explicit cast is already registered)
      if (registeredNames.isEmpty) {
        final nameRegex = RegExp(r'\b([A-Z][a-z]{2,})\b');
        for (final m in nameRegex.allMatches(clause)) {
          final candidate = m.group(1)!;
          if (!nonNames.contains(candidate) &&
              !_invalidCharacterTokens.contains(candidate.toLowerCase())) {
            return resolveAlias(candidate);
          }
        }
      }
      return null;
    }

    // Priority A: Immediate post-quote attribution (e.g., "'Hello!' cheered Luna warmly.")
    final postSpeaker = matchSpeakerInClause(postClause);
    if (postSpeaker != null) {
      _recordActiveSpeaker(cleanStory, postSpeaker, fullPageText);
      return postSpeaker;
    }

    // Priority B: Immediate pre-quote attribution (e.g., "Luna smiled and said, 'Hello!'")
    final preSpeaker = matchSpeakerInClause(preClause);
    if (preSpeaker != null) {
      _recordActiveSpeaker(cleanStory, preSpeaker, fullPageText);
      return preSpeaker;
    }

    // Priority C: Active speaker memory
    if (_lastActiveSpeaker.containsKey(cleanStory) && _lastActiveSpeaker[cleanStory]!.isNotEmpty) {
      return _lastActiveSpeaker[cleanStory]!;
    }

    // Priority D: Fallback protagonist
    final protagonist = (storyTitle.isNotEmpty) ? extractProtagonistName(storyTitle) : 'Hero';
    _recordActiveSpeaker(cleanStory, protagonist, fullPageText);
    return protagonist;
  }

  /// Resolves "he" or "she" to the active character of that gender
  static String _resolvePronounSpeaker(String cleanStory, String pronoun, String pageText, String storyTitle) {
    if (pronoun == 'he') {
      if (_lastActiveMaleSpeaker.containsKey(cleanStory) && _lastActiveMaleSpeaker[cleanStory]!.isNotEmpty) {
        return _lastActiveMaleSpeaker[cleanStory]!;
      }
      final protagonist = (storyTitle.isNotEmpty) ? extractProtagonistName(storyTitle) : 'Hero';
      if (_detectGender(protagonist, pageText) == 'male') {
        return protagonist;
      }
      for (final name in _maleNames) {
        if (RegExp('\\b$name\\b', caseSensitive: false).hasMatch(pageText)) {
          return name[0].toUpperCase() + name.substring(1);
        }
      }
      return protagonist;
    } else {
      if (_lastActiveFemaleSpeaker.containsKey(cleanStory) && _lastActiveFemaleSpeaker[cleanStory]!.isNotEmpty) {
        return _lastActiveFemaleSpeaker[cleanStory]!;
      }
      final protagonist = (storyTitle.isNotEmpty) ? extractProtagonistName(storyTitle) : 'Hero';
      if (_detectGender(protagonist, pageText) == 'female') {
        return protagonist;
      }
      for (final name in _femaleNames) {
        if (RegExp('\\b$name\\b', caseSensitive: false).hasMatch(pageText)) {
          return name[0].toUpperCase() + name.substring(1);
        }
      }
      return (protagonist != 'Hero' && _detectGender(protagonist, pageText) == 'female') ? protagonist : 'Luna';
    }
  }

  /// Records active speaker in session memory using locked character gender
  static void _recordActiveSpeaker(String cleanStory, String speaker, String contextText) {
    final canonical = _resolveCanonicalCharacterKey(cleanStory, speaker);
    _lastActiveSpeaker[cleanStory] = canonical;
    final gender = getCharacterGender(cleanStory, canonical, contextText: contextText);
    if (gender == 'male') {
      _lastActiveMaleSpeaker[cleanStory] = canonical;
    } else {
      _lastActiveFemaleSpeaker[cleanStory] = canonical;
    }
  }

  /// Helper to get all registered character names in a story
  static List<String> _getRegisteredCharactersInStory(String cleanStory) {
    final List<String> names = [];
    _characterVoiceCache.forEach((key, voice) {
      if (key.startsWith('$cleanStory:')) {
        final charPart = key.substring(cleanStory.length + 1);
        if (charPart.isNotEmpty) {
          names.add(charPart[0].toUpperCase() + charPart.substring(1));
        }
      }
    });
    return names;
  }

  /// Detects baseline story emotion for single-voice synthesis fallback (child-paced clarity)
  static Map<String, String> _detectStoryEmotion(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('sad') || lower.contains('cry') || lower.contains('crying') || lower.contains('tears') || lower.contains('lonely') || lower.contains('sorrow') || lower.contains('mourn')) {
      return {'style': 'sad', 'rate': '-14%', 'pitch': '-4%'};
    }
    if (lower.contains('happy') || lower.contains('joy') || lower.contains('laugh') || lower.contains('excited') || lower.contains('smile') || lower.contains('cheerful') || lower.contains('yay') || lower.contains('hurray')) {
      return {'style': 'cheerful', 'rate': '-8%', 'pitch': '+3%'};
    }
    if (lower.contains('scared') || lower.contains('afraid') || lower.contains('fear') || lower.contains('dark') || lower.contains('monster') || lower.contains('spooky') || lower.contains('danger') || lower.contains('creepy')) {
      return {'style': 'terrified', 'rate': '-10%', 'pitch': '+5%'};
    }
    if (lower.contains('shouted') || lower.contains('screamed') || lower.contains('yelled') || lower.contains('run!') || lower.contains('help!')) {
      return {'style': 'shouting', 'rate': '-6%', 'pitch': '+4%'};
    }
    if (lower.contains('whispered') || lower.contains('secret') || lower.contains('quiet') || lower.contains('hush') || lower.contains('softly')) {
      return {'style': 'whispering', 'rate': '-14%', 'pitch': '-3%'};
    }
    if (lower.contains('hope') || lower.contains('wish') || lower.contains('dream')) {
      return {'style': 'hopeful', 'rate': '-10%', 'pitch': '+2%'};
    }
    return {'style': 'narration-professional', 'rate': '-6%', 'pitch': '+0%'};
  }

  /// Builds multi-voice SSML for a story page via AgenticAudioDirectorService
  static String buildMultiVoiceSsml({
    required String text,
    required String storyTitle,
  }) {
    return AgenticAudioDirectorService.directAndBuildSsml(
      pageText: text,
      storyTitle: storyTitle,
    );
  }

  /// Synthesizes pre-built SSML via Azure Neural TTS (retries once on 429/5xx or timeout).
  Future<Uint8List?> synthesizeSsml(
    String ssml, {
    BuildContext? context,
  }) async {
    final String region = ApiConfig.azureTtsRegion;
    final String key = ApiConfig.azureTtsKey;

    if (key.isEmpty || key == 'YOUR_AZURE_SPEECH_KEY_HERE') {
      if (context != null && context.mounted) {
        CustomToast.showError(context, '❌ Azure Key not configured');
      }
      return null;
    }

    final String url = 'https://$region.tts.speech.microsoft.com/cognitiveservices/v1';

    for (int attempt = 1; attempt <= 2; attempt++) {
      try {
        final response = await http.post(
          Uri.parse(url),
          headers: {
            'Ocp-Apim-Subscription-Key': key,
            'Content-Type': 'application/ssml+xml',
            'X-Microsoft-OutputFormat': 'audio-24khz-160kbitrate-mono-mp3',
            'User-Agent': 'StoryNestApp',
          },
          body: ssml,
        ).timeout(const Duration(seconds: 20));

        if (response.statusCode == 200) {
          return response.bodyBytes;
        }
        debugPrint('❌ Azure TTS MultiVoice Error ${response.statusCode} (attempt $attempt): ${response.body}');
        if (attempt == 1 && (response.statusCode == 429 || response.statusCode >= 500)) {
          await Future.delayed(const Duration(milliseconds: 900));
          continue;
        }
        return null;
      } catch (e) {
        debugPrint('❌ Azure TTS Exception (attempt $attempt): $e');
        if (attempt == 1) {
          await Future.delayed(const Duration(milliseconds: 600));
          continue;
        }
        return null;
      }
    }
    return null;
  }

  /// Synthesizes multi-voice SSML for story page with single narrator + character voices
  Future<Uint8List?> synthesizeMultiVoicePage({
    required String text,
    required String storyTitle,
    BuildContext? context,
  }) async {
    final String ssml = buildMultiVoiceSsml(text: text, storyTitle: storyTitle);
    return synthesizeSsml(ssml, context: context);
  }

  /// Plays pre-synthesized MP3 audio bytes retrieved from Supabase (`stories.page_tts_audio`)
  /// so no live Azure TTS API call or voice assignment occurs at reading time.
  Future<bool> playPreStoredAudioBytes(Uint8List audioBytes) async {
    if (audioBytes.isEmpty) return false;
    try {
      await _audioPlayer.stop();
      await _audioPlayer.setVolume(0.85);

      if (kIsWeb) {
        await _audioPlayer.play(BytesSource(audioBytes));
      } else {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/azure_tts_story.mp3');
        await file.writeAsBytes(audioBytes);
        await _audioPlayer.play(DeviceFileSource(file.path));
      }

      _isPlaying = true;
      return true;
    } catch (e) {
      debugPrint('❌ Pre-stored audio bytes playback error: $e');
      _isPlaying = false;
      return false;
    }
  }

  /// Downloads and locally caches an HTTPS TTS audio URL if not already present on disk.
  static Future<Uint8List?> _getOrFetchCachedAudioUrl(
    String trimmedUrl, {
    String? cacheKey,
  }) async {
    final normKey = cacheKey?.trim() ?? '';
    if (normKey.isNotEmpty) {
      final byKey = await LocalStoryCache.loadAudioBytes(normKey);
      if (byKey != null && byKey.isNotEmpty) {
        return byKey;
      }
    }
    final byUrl = await LocalStoryCache.loadAudioBytes(trimmedUrl);
    if (byUrl != null && byUrl.isNotEmpty) {
      if (normKey.isNotEmpty) {
        LocalStoryCache.saveAudioBytes(normKey, byUrl);
      }
      return byUrl;
    }
    try {
      final resp = await http.get(Uri.parse(trimmedUrl)).timeout(const Duration(seconds: 15));
      if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
        await LocalStoryCache.saveAudioBytes(trimmedUrl, resp.bodyBytes);
        if (normKey.isNotEmpty) {
          await LocalStoryCache.saveAudioBytes(normKey, resp.bodyBytes);
        }
        return resp.bodyBytes;
      }
    } catch (_) {}
    return null;
  }

  /// Warms a pre-stored HTTPS TTS audio URL into local disk cache without playing it.
  static Future<void> cacheAudioUrlIfNeeded(
    String audioRef, {
    String? cacheKey,
  }) async {
    final trimmed = audioRef.trim();
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return;
    }
    await _getOrFetchCachedAudioUrl(trimmed, cacheKey: cacheKey);
  }

  /// Plays a pre-stored TTS audio entry from Supabase (either an HTTPS Storage URL or `data:audio/mp3;base64,...`).
  Future<bool> playPreStoredAudioRef(String audioRef, {String? cacheKey}) async {
    final trimmed = audioRef.trim();
    if (trimmed.isEmpty) return false;
    final normKey = cacheKey?.trim() ?? '';
    try {
      if (trimmed.startsWith('data:audio/')) {
        final commaIdx = trimmed.indexOf(',');
        if (commaIdx != -1) {
          final bytes = Uint8List.fromList(
            Uri.parse(trimmed).data?.contentAsBytes() ?? const <int>[],
          );
          if (bytes.isNotEmpty) {
            if (normKey.isNotEmpty) {
              LocalStoryCache.saveAudioBytes(normKey, bytes);
            }
            return await playPreStoredAudioBytes(bytes);
          }
        }
      }
      if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
        final audioBytes = await _getOrFetchCachedAudioUrl(trimmed, cacheKey: normKey);
        if (audioBytes != null && audioBytes.isNotEmpty) {
          return await playPreStoredAudioBytes(audioBytes);
        }
      }
    } catch (e) {
      debugPrint('⚠️ Failed to play pre-stored audio ref ($trimmed): $e');
    }
    return false;
  }

  /// Speaks story page with multi-voice character dialogues + single narrator voice
  Future<bool> speakStoryPage(
    String text, {
    required String storyTitle,
    BuildContext? context,
    Uint8List? outSynthesizedBytesCallback,
  }) async {
    debugPrint('🎙️ speakStoryPage() — Title: $storyTitle');

    final audioBytes = await synthesizeMultiVoicePage(
      text: text,
      storyTitle: storyTitle,
      context: context,
    );

    if (audioBytes == null || audioBytes.isEmpty) {
      // Fallback to single voice speakText
      final defaultVoice = getNarratorVoice(storyTitle);
      return speakText(
        text,
        voiceName: defaultVoice,
        context: (context != null && context.mounted) ? context : null,
      );
    }

    return playPreStoredAudioBytes(audioBytes);
  }

  // ── SSML BUILDER ──────────────────────────────────────────────────────────
  /// Builds expressive SSML with detected emotion, dramatic pacing, and sentence pauses
  static String _buildExpressiveSsml({
    required String text,
    required String voiceName,
    required String style,
    required String rate,
    required String pitch,
  }) {
    // Clean text for XML safety
    final String cleanText = text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');

    // Add natural audiobook breath pauses between sentences
    final String textWithPauses = cleanText
        .replaceAll(RegExp(r'\.\s+'), '.<break time="300ms"/> ')
        .replaceAll(RegExp(r'!\s+'), '!<break time="250ms"/> ')
        .replaceAll(RegExp(r'\?\s+'), '?<break time="280ms"/> ')
        .replaceAll(RegExp(r',\s+'), ',<break time="120ms"/> ')
        .replaceAll(RegExp(r'…'), '…<break time="450ms"/>');

    return '''<speak version='1.0' xml:lang='en-US' xmlns='http://www.w3.org/2001/10/synthesis' xmlns:mstts='https://www.w3.org/2001/mstts'>
    <voice name='$voiceName'>
        <mstts:express-as style='$style' styledegree='1.5'>
            <prosody rate='$rate' pitch='$pitch' volume='90%'>
                $textWithPauses
            </prosody>
        </mstts:express-as>
    </voice>
</speak>''';
  }

  // ── SYNTHESIS ─────────────────────────────────────────────────────────────
  /// Converts text into expressive audio bytes using Azure Neural TTS
  Future<Uint8List?> synthesizeSpeech({
    required String text,
    required String voiceName,
    String? forceStyle,
    BuildContext? context,
  }) async {
    final String region = ApiConfig.azureTtsRegion;
    final String key = ApiConfig.azureTtsKey;

    debugPrint('🔊 Azure TTS: Starting expressive synthesis...');
    debugPrint('🔊 Voice: $voiceName | Region: $region');

    if (key.isEmpty || key == 'YOUR_AZURE_SPEECH_KEY_HERE') {
      if (context != null && context.mounted) {
        CustomToast.showError(context, '❌ Azure Key not configured');
      }
      return null;
    }

    // Auto-detect emotion from story text
    final emotion = _detectStoryEmotion(text);
    final style = forceStyle ?? emotion['style']!;
    final rate  = emotion['rate']!;
    final pitch = emotion['pitch']!;

    debugPrint('🎭 Detected emotion style: $style | rate: $rate | pitch: $pitch');

    final String url = 'https://$region.tts.speech.microsoft.com/cognitiveservices/v1';

    final String ssml = _buildExpressiveSsml(
      text: text,
      voiceName: voiceName,
      style: style,
      rate: rate,
      pitch: pitch,
    );

    try {
      debugPrint('🔊 Azure TTS: Calling endpoint...');
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Ocp-Apim-Subscription-Key': key,
          'Content-Type': 'application/ssml+xml',
          'X-Microsoft-OutputFormat': 'audio-24khz-160kbitrate-mono-mp3',
          'User-Agent': 'StoryNestApp',
        },
        body: ssml,
      ).timeout(const Duration(seconds: 20));

      debugPrint('🔊 Azure TTS: Response status ${response.statusCode}');

      if (response.statusCode == 200) {
        debugPrint('✅ Azure TTS: Got ${response.bodyBytes.length} bytes (style: $style)');
        return response.bodyBytes;
      } else {
        final errorMsg = '${response.statusCode}: ${response.body}';
        debugPrint('❌ Azure TTS Error $errorMsg');
        if (context != null && context.mounted) {
          CustomToast.showError(context, '❌ Azure TTS Error ${response.statusCode}');
        }
        return null;
      }
    } on SocketException catch (e) {
      debugPrint('❌ Azure TTS Network Error: $e');
      if (context != null && context.mounted) {
        CustomToast.showError(context, '❌ No internet for TTS');
      }
      return null;
    } catch (e) {
      debugPrint('❌ Azure TTS Exception: $e');
      if (context != null && context.mounted) {
        CustomToast.showError(context, '❌ TTS Error: ${e.toString().substring(0, e.toString().length.clamp(0, 60))}');
      }
      return null;
    }
  }

  // ── PLAY ──────────────────────────────────────────────────────────────────
  /// Synthesizes expressive speech and plays it
  Future<bool> speakText(
    String text, {
    required String voiceName,
    BuildContext? context,
  }) async {
    debugPrint('🎙️ speakText() — voice: $voiceName');

    final audioBytes = await synthesizeSpeech(
      text: text,
      voiceName: voiceName,
      context: context,
    );

    if (audioBytes == null || audioBytes.isEmpty) {
      debugPrint('❌ No audio bytes from Azure.');
      _isPlaying = false;
      return false;
    }

    try {
      await _audioPlayer.stop();
      await _audioPlayer.setVolume(0.8);

      if (kIsWeb) {
        await _audioPlayer.play(BytesSource(audioBytes));
      } else {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/azure_tts_story.mp3');
        await file.writeAsBytes(audioBytes);
        debugPrint('✅ Temp file: ${file.path}');
        await _audioPlayer.play(DeviceFileSource(file.path));
      }

      _isPlaying = true;
      debugPrint('✅ Expressive audio playback started!');
      return true;
    } catch (e) {
      debugPrint('❌ Playback error: $e');
      _isPlaying = false;
      if (context != null && context.mounted) {
        CustomToast.showError(context, '❌ Audio playback failed');
      }
      return false;
    }
  }

  Future<void> pause() async {
    _isPlaying = false;
    await _audioPlayer.pause();
  }

  Future<void> resume() async {
    await _audioPlayer.resume();
    _isPlaying = true;
  }

  Future<void> stop() async {
    _isPlaying = false;
    await _audioPlayer.stop();
  }

  void dispose() {
    _isPlaying = false;
    _audioPlayer.dispose();
  }
}
