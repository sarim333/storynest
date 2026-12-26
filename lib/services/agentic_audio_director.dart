// ignore_for_file: avoid_print
import 'package:flutter/foundation.dart';
import 'azure_tts_service.dart';

/// 🎭 Agentic Audio Director Service (Theatrical Edition)
/// Autonomous Multi-Agent Voice Pipeline for StoryNest Narration
///
/// Pipeline Architecture:
/// ┌─────────────────────────────────────────────────────────────┐
/// │  Agent 1: ScriptSegmentationAgent                          │
/// │  → Isolates Narrator text vs. Character dialogue            │
/// │  → Extracts emotional attribution cues (e.g. "he sobbed")   │
/// │  → Assigns certified expressive voices per character gender │
/// ├─────────────────────────────────────────────────────────────┤
/// │  Agent 2: MultiFactorEmotionDirectorAgent                   │
/// │  → 3-tier analysis: Scene Atmosphere + Delivery Cue + Quote │
/// │  → Applies vivid express-as styles (styledegree up to 2.0)  │
/// │  → Modulates pitch, speech rate & volume per emotion       │
/// │  → Directs narrator atmospheric pacing to match scene mood │
/// ├─────────────────────────────────────────────────────────────┤
/// │  Agent 3: TheatricalPacingAgent                             │
/// │  → Context-sensitive breath pauses (somber, snappy, eerie)  │
/// │  → Natural speaker transitions & suspenseful ellipses       │
/// ├─────────────────────────────────────────────────────────────┤
/// │  Agent 4: SsmlAssemblyAgent                                │
/// │  → Compiles W3C/Microsoft compliant multi-voice SSML        │
/// │  → Enforces volume dynamics (shout 100%, whisper 75%)       │
/// └─────────────────────────────────────────────────────────────┘
class AgenticAudioDirectorService {

  /// Executes the full agentic audio direction pipeline for a story page.
  /// Each agent processes sequentially, passing enriched data to the next.
  static String directAndBuildSsml({
    required String pageText,
    required String storyTitle,
  }) {
    print('\n🎬 [Agentic Voice Director] ═══════════════════════════════════════');
    print('🎬 [Agentic Voice Director] Starting Multi-Agent Voice Narration for: "$storyTitle"');

    // ── AGENT 1: Character Voice Casting & Script Segmentation ───────
    print('📜 [Agent 1: Voice Casting & Script Segmentation] Analyzing script, dialogue speakers & gender...');
    final segments = _agent1CharacterVoiceCastingAndSegmentation(pageText, storyTitle);
    print('📜 [Agent 1] Extracted ${segments.length} theatrical segments with exclusive character voices.');

    // ── AGENT 2: Multi-Factor Emotion Direction ───────────────────────
    print('🎭 [Agent 2: EmotionDirector] Analyzing scene mood & character acting...');
    final emotionSegments = _agent2EmotionAnalysis(segments);
    print('🎭 [Agent 2: EmotionDirector] Emotional acoustic directing complete');

    // ── AGENT 3: Theatrical Audiobook Pacing ──────────────────────────
    print('⏱️ [Agent 3: TheatricalPacing] Sculpting dramatic pauses & breaths...');
    final pacedSegments = _agent3AudiobookPacing(emotionSegments);
    print('⏱️ [Agent 3: TheatricalPacing] Theatrical timing applied');

    // ── AGENT 4: SSML Audio Engineering ───────────────────────────────
    print('🔧 [Agent 4: SsmlAssembly] Assembling multi-voice SSML document...');
    final ssml = _agent4SsmlAssembly(pacedSegments);
    print('✅ [Agentic Voice Director] Pipeline Complete: Theatrical Audio Ready');
    print('🎬 [Agentic Voice Director] ═══════════════════════════════════════\n');

    return ssml;
  }

  // ══════════════════════════════════════════════════════════════════════
  // AGENT 1: AUTONOMOUS CHARACTER VOICE CASTING & SCRIPT SEGMENTATION
  // 1. Isolates narrator prose and character dialogue blocks.
  // 2. Identifies every speaker and verifies their gender (male vs female).
  // 3. Strictly assigns EACH character their OWN distinct neural voice:
  //    - Male character   → Assigned exclusive MALE neural voice
  //    - Female character → Assigned exclusive FEMALE neural voice
  //    - Enforces 100% voice exclusivity (no characters share the same voice).
  // ══════════════════════════════════════════════════════════════════════
  static List<Map<String, String>> _agent1CharacterVoiceCastingAndSegmentation(String text, String storyTitle) {
    final narratorVoice = AzureTtsService.getNarratorVoice(storyTitle);
    final RegExp quoteRegex = RegExp(
      r'("[^"]+"|[\u201C][^\u201D]+[\u201D]|[\u2018][^\u2019]+[\u2019]|(?<=^|[\s(])\x27(.+?)\x27(?=\s|$|[.,!?;:)]))',
    );
    final matches = quoteRegex.allMatches(text);

    final List<Map<String, String>> segments = [];
    final Map<String, String> characterCastTable = {};

    if (matches.isEmpty) {
      // Pure narration — no dialogue detected
      segments.add({
        'type': 'narration',
        'speaker': 'Narrator',
        'voice': narratorVoice,
        'gender': 'narrator',
        'text': text,
        'attribution': '',
      });
      print('   -> [Agent 1] Pure narration passage (Narrator Voice: $narratorVoice)');
    } else {
      int lastEnd = 0;
      for (final match in matches) {
        // Narration preceding the quote
        final beforeText = text.substring(lastEnd, match.start).trim();
        if (beforeText.isNotEmpty) {
          segments.add({
            'type': 'narration',
            'speaker': 'Narrator',
            'voice': narratorVoice,
            'gender': 'narrator',
            'text': beforeText,
            'attribution': '',
          });
        }

        // The dialogue itself
        final rawQuote = match.group(0)!.trim();
        final cleanQuoteText = rawQuote.replaceAll(RegExp(r'^["\u201C\u2018\x27]|["\u201D\u2019\x27]$'), '').trim();

        // Extract ONLY this quote's immediate pre/post attribution clause (never bleed into adjacent quotes/sentences)
        final String afterRaw = text.substring(match.end);
        final postEndMatch = RegExp(r'[.!?]|["\u201C\u2018]|\s\x27').firstMatch(afterRaw);
        final String postClause = postEndMatch != null
            ? afterRaw.substring(0, postEndMatch.end).trim()
            : afterRaw.substring(0, afterRaw.length.clamp(0, 65)).trim();

        final String beforeRaw = text.substring(0, match.start);
        final preParts = beforeRaw.split(RegExp(r'[.!?]["\u201D\u2019\x27]?|\s+["\u201D\u2019\x27]\s+'));
        final String preClause = preParts.isNotEmpty ? preParts.last.trim() : beforeRaw.trim();
        final String attributionWindow = postClause.isNotEmpty ? postClause : preClause;

        // Detect speaker name using exact quote offsets
        final speakerName = AzureTtsService.detectSpeakerName(
          text,
          rawQuote,
          storyTitle: storyTitle,
          quoteStart: match.start,
          quoteEnd: match.end,
        );
        // Determine gender (male vs female)
        final gender = AzureTtsService.getCharacterGender(storyTitle, speakerName, contextText: text);
        // Determine character voice category (angry -> deep, else child-first by default)
        final category = AzureTtsService.getCharacterCategory(
          storyTitle,
          speakerName,
          traitText: attributionWindow,
          contextText: text,
        );
        // Assign / retrieve exclusive gender- & category-matched voice
        final charVoice = AzureTtsService.getCharacterVoice(
          storyTitle,
          speakerName,
          contextText: text,
          explicitCategory: category,
          traitText: attributionWindow,
        );

        characterCastTable[speakerName] = '$charVoice (${gender == 'female' ? 'Female' : 'Male'} · $category)';

        segments.add({
          'type': 'dialogue',
          'speaker': speakerName,
          'voice': charVoice,
          'gender': gender,
          'category': category,
          'text': cleanQuoteText,
          'attribution': attributionWindow,
        });

        lastEnd = match.end;
      }

      // Narration following the last quote
      final afterText = text.substring(lastEnd).trim();
      if (afterText.isNotEmpty) {
        segments.add({
          'type': 'narration',
          'speaker': 'Narrator',
          'voice': narratorVoice,
          'gender': 'narrator',
          'text': afterText,
          'attribution': '',
        });
      }

      // Display Scene Character Voice Casting Table
      print('   ┌────────────────────────────────────────────────────────────────────────┐');
      print('   │ 🎭 [Agent 1: Voice Casting Agent] Active Scene Voice Cast Assignments:   │');
      final narratorLine = '   │ 🎙️ Narrator                 | Voice: $narratorVoice'.padRight(75);
      print('$narratorLine│');
      characterCastTable.forEach((name, voiceInfo) {
        final icon = voiceInfo.contains('Female') ? '👧' : '👦';
        final nameCol = '   │ $icon $name'.padRight(32);
        final voiceCol = '| Voice: $voiceInfo'.padRight(43);
        print('$nameCol$voiceCol│');
      });
      print('   └────────────────────────────────────────────────────────────────────────┘');
    }

    return segments;
  }

  // ══════════════════════════════════════════════════════════════════════
  // AGENT 2: MULTI-FACTOR EMOTIONAL VOICE DIRECTOR
  // Evaluates scene atmosphere, character delivery cue, and text sentiment.
  // Directs character voices with vivid express-as styles (degree up to 2.0)
  // and acoustically tunes pitch, rate, and volume.
  // Also gives the Narrator subtle atmospheric coloring to set the mood.
  // ══════════════════════════════════════════════════════════════════════
  static List<Map<String, String>> _agent2EmotionAnalysis(List<Map<String, String>> rawSegments) {
    final List<Map<String, String>> enriched = [];

    // Analyze whole page atmosphere for narrator context
    final String pageSummary = rawSegments.map((s) => s['text']!).join(' ').toLowerCase();
    final String overallAtmosphere = _detectAtmosphere(pageSummary);

    for (int i = 0; i < rawSegments.length; i++) {
      final seg = rawSegments[i];
      final rawText = seg['text']!;
      final isNarration = seg['type'] == 'narration';

      if (isNarration) {
        // ── NARRATOR: Professional storytelling with atmospheric mood ─
        // The narrator maintains their consistent warm voice, but adapts
        // tempo and subtle pitch to fit the scene's emotional gravity.
        final narratorTuning = _tuneNarratorForAtmosphere(overallAtmosphere);
        enriched.add({
          ...seg,
          'style': 'narration-professional',
          'rate': narratorTuning['rate']!,
          'pitch': narratorTuning['pitch']!,
          'styledegree': '1.5',
          'volume': narratorTuning['volume']!,
        });
        debugPrint('   → [Narrator] Consistent storytelling style (${narratorTuning['mood']})');
      } else {
        // ── CHARACTER DIALOGUE: Child-friendly slow pace + category vocal depth ──
        final attributionCue = seg['attribution'] ?? '';
        final category = seg['category'] ?? AzureTtsService.categoryChild;
        final gender = seg['gender'] ?? 'male';
        final voice = seg['voice'] ?? '';
        final emotion = _detectTheatricalEmotion(
          dialogueText: rawText,
          attributionCue: attributionCue,
          sceneAtmosphere: overallAtmosphere,
          characterCategory: category,
          gender: gender,
          voiceName: voice,
        );

        enriched.add({
          ...seg,
          'style': emotion['style']!,
          'rate': emotion['rate']!,
          'pitch': emotion['pitch']!,
          'styledegree': emotion['styledegree']!,
          'volume': emotion['volume']!,
        });
        debugPrint('   → [${seg['speaker']}] Acting Emotion: ${emotion['style']!.toUpperCase()} (degree: ${emotion['styledegree']}, rate: ${emotion['rate']}, pitch: ${emotion['pitch']})');
      }
    }

    return enriched;
  }

  /// Detects the prevailing emotional atmosphere of the entire page
  static String _detectAtmosphere(String text) {
    if (RegExp(r'sob|tear|cried|crying|sad|lost|alone|heartbroken|grief|farewell|sorrow|gloomy').hasMatch(text)) {
      return 'somber';
    }
    if (RegExp(r'monster|dark|spooky|creepy|shadow|terror|terrified|scared|fear|trembl|shiver|nightmare').hasMatch(text)) {
      return 'suspenseful';
    }
    if (RegExp(r'shout|scream|hurry|run!|danger|fire|escape|dive|blast|alarm|rush').hasMatch(text)) {
      return 'intense';
    }
    if (RegExp(r'laugh|smile|happy|cheer|wonder|sparkl|magic|delight|joy|celebrat|sunshine').hasMatch(text)) {
      return 'joyful';
    }
    return 'neutral';
  }

  /// Tunes narrator prosody to complement the scene atmosphere without rushing children
  static Map<String, String> _tuneNarratorForAtmosphere(String atmosphere) {
    switch (atmosphere) {
      case 'somber':
        return {'rate': '-8%', 'pitch': '-2%', 'volume': '88%', 'mood': 'somber gravity'};
      case 'suspenseful':
        return {'rate': '-9%', 'pitch': '-1%', 'volume': '88%', 'mood': 'suspenseful buildup'};
      case 'intense':
        return {'rate': '-4%', 'pitch': '+1%', 'volume': '92%', 'mood': 'urgent momentum'};
      case 'joyful':
        return {'rate': '-5%', 'pitch': '+2%', 'volume': '92%', 'mood': 'warm celebration'};
      default:
        return {'rate': '-6%', 'pitch': '+1%', 'volume': '90%', 'mood': 'warm classic bedtime'};
    }
  }

  /// Parses an SSML percentage string like '-10%' or '+4%' into an integer.
  static int _parsePercent(String value) {
    return int.tryParse(value.replaceAll('%', '').trim()) ?? 0;
  }

  /// Formats an integer percentage into a signed SSML value like '-12%' or '+4%'.
  static String _formatSignedPercent(int value) {
    return value >= 0 ? '+$value%' : '$value%';
  }

  /// Applies character-category vocal depth & guarantees slow, child-friendly dialogue pacing
  /// so children always have time to process and understand each line.
  static Map<String, String> _applyCategoryAndChildPacing({
    required Map<String, String> emotion,
    required String characterCategory,
    required String gender,
    required String voiceName,
  }) {
    final int baseRate = _parsePercent(emotion['rate'] ?? '-10%');
    final int basePitch = _parsePercent(emotion['pitch'] ?? '+0%');
    final bool isNativeChildVoice =
        voiceName == 'en-US-AnaNeural' || voiceName == 'en-GB-MaisieNeural';

    int pitchDelta = 0;
    int rateOffset = 0;
    String style = emotion['style']!;
    String styledegree = emotion['styledegree'] ?? '1.6';

    switch (characterCategory) {
      case AzureTtsService.categoryAngry:
        // Deeper vocal weight for angry/grumpy/fierce characters; keep speech unhurried & heavy
        pitchDelta = (gender == 'male') ? -8 : -5;
        rateOffset = -2;
        if (style == 'cheerful' || style == 'hopeful') {
          style = 'angry';
          styledegree = '1.6';
        }
        break;
      case AzureTtsService.categoryWise:
        pitchDelta = (gender == 'male') ? -4 : -2;
        rateOffset = -3;
        break;
      case AzureTtsService.categoryAnimalsBig:
        // Heavyweight bears, whales, dinosaurs get deep warm resonance and slower unhurried speech
        pitchDelta = (gender == 'male') ? -6 : -3;
        rateOffset = -3;
        break;
      case AzureTtsService.categoryAnimalsTiny:
        // Tiny critters and birds stay bright & child-like while remaining easy for kids to follow
        pitchDelta = isNativeChildVoice ? 1 : (gender == 'male' ? 5 : 3);
        rateOffset = -1;
        break;
      case AzureTtsService.categoryAnimalsAquatic:
        pitchDelta = isNativeChildVoice ? 0 : (gender == 'male' ? 2 : 1);
        rateOffset = -2;
        break;
      case AzureTtsService.categoryAnimals:
        pitchDelta = isNativeChildVoice ? 0 : (gender == 'male' ? 3 : 2);
        rateOffset = -1;
        break;
      case AzureTtsService.categoryMagical:
        // Light shimmering storybook tone with calm pauses
        pitchDelta = isNativeChildVoice ? 1 : (gender == 'male' ? 4 : 3);
        rateOffset = -2;
        break;
      case AzureTtsService.categoryHeroic:
        pitchDelta = isNativeChildVoice ? 0 : (gender == 'male' ? 1 : 1);
        rateOffset = -1;
        break;
      case AzureTtsService.categoryRobot:
        // Crisp steady clockwork cadence
        pitchDelta = 0;
        rateOffset = -2;
        break;
      case AzureTtsService.categoryGentle:
        pitchDelta = isNativeChildVoice ? 0 : 1;
        rateOffset = -3;
        break;
      case AzureTtsService.categoryPlayful:
        pitchDelta = isNativeChildVoice ? 1 : (gender == 'male' ? 4 : 2);
        rateOffset = 0;
        break;
      case AzureTtsService.categoryChild:
      default:
        // Slight youthful lift when using youthful voices so characters sound kid-like
        pitchDelta = isNativeChildVoice ? 0 : (gender == 'male' ? 4 : 2);
        rateOffset = -1;
        break;
    }

    // Hard cap dialogue speed between -18% and -6% so voices are NEVER rushed/pacy for children
    final int finalRate = (baseRate + rateOffset).clamp(-18, -6);
    final int finalPitch = (basePitch + pitchDelta).clamp(-18, 12);

    return {
      ...emotion,
      'style': style,
      'styledegree': styledegree,
      'rate': _formatSignedPercent(finalRate),
      'pitch': _formatSignedPercent(finalPitch),
    };
  }

  /// 3-Tier Emotion Detection Engine for Character Acting
  /// Tier 1: Spoken Delivery Action Cues (highest precedence)
  /// Tier 2: Sentiment Words inside the dialogue itself
  /// Tier 3: Scene Atmosphere & Punctuation + Character Archetype & Child Pacing
  static Map<String, String> _detectTheatricalEmotion({
    required String dialogueText,
    required String attributionCue,
    required String sceneAtmosphere,
    String characterCategory = AzureTtsService.categoryChild,
    String gender = 'male',
    String voiceName = '',
  }) {
    final combined = '$attributionCue $dialogueText'.toLowerCase();
    final dText = dialogueText.toLowerCase();

    Map<String, String> detected;

    // 1. SADNESS / WEEPING / GRIEF
    if (RegExp(r'cried|crying|tears|sobbed|sobbing|sniffled|wept|weeping|grief|sad|sadly|sorrow|lonely|alone|lost my|heartbroken|never find|miss my|farewell|goodbye forever|hurts|hopeless|slumped down').hasMatch(combined)) {
      detected = {
        'style': 'sad',
        'styledegree': '1.9',
        'rate': '-15%',
        'pitch': '-4%',
        'volume': '82%',
      };
    } else if (RegExp(r'terrified|terror|horror|scared|frightened|afraid|creepy monster|dark shadow|shivered|trembled|trembling with fear|gasped in fear|panic|shaking|trapped|what if it eats|crept across').hasMatch(combined)) {
      // 2. TERROR / FEAR (tension via pitch/style, still unhurried for child comprehension)
      detected = {
        'style': 'terrified',
        'styledegree': '1.9',
        'rate': '-9%',
        'pitch': '+6%',
        'volume': '90%',
      };
    } else if (RegExp(r'whisper|whispered|whispering|secret|quietly|quiet|hush|tiptoe|tiptoed|sneaked|crept|softly|shh|shhh|silent|murmur|murmured|breathed|sleeping giant|don.t make a sound').hasMatch(combined)) {
      // 3. WHISPERING / SNEAKING / SECRETS
      detected = {
        'style': 'whispering',
        'styledegree': '2.0',
        'rate': '-15%',
        'pitch': '-2%',
        'volume': '76%',
      };
    } else if (RegExp(r'shouted|shouting|yelled|yelling|screamed|roared|bellowed|called out|cried out|run!|hurry!|look out!|watch out!|danger!|help!|grab my|hold on!|stop!|jump!|before it snaps').hasMatch(combined)) {
      // 4. SHOUTING / URGENT ACTION (clear loud projection, never motor-mouth fast)
      detected = {
        'style': 'shouting',
        'styledegree': '1.9',
        'rate': '-6%',
        'pitch': '+6%',
        'volume': '98%',
      };
    } else if (RegExp(r'angry|angrily|furious|rage|stomped|glared|growled|grumbled|snarled|slammed|how dare you|leave him alone|not fair|fight back').hasMatch(combined)) {
      // 5. ANGRY / DEFIANT / BRAVE CONFRONTATION (deep deliberate cadence)
      detected = {
        'style': 'angry',
        'styledegree': '1.8',
        'rate': '-10%',
        'pitch': '-2%',
        'volume': '95%',
      };
    } else if (RegExp(r'laughed|laughing|laughter|giggled|giggling|chuckle|chuckled|smiled|grinned|happy|happily|delighted|joy|yay|hooray|hurray|cheered|we did it|found the|best friend|celebrate|pure joy').hasMatch(combined)) {
      // 6. CHEERFUL / JUBILANT / LAUGHTER (warm & upbeat without rushing)
      detected = {
        'style': 'cheerful',
        'styledegree': '1.8',
        'rate': '-10%',
        'pitch': '+4%',
        'volume': '92%',
      };
    } else if (RegExp(r'excited|excitedly|amazing|incredible|wow|wonder|magic|magical|sparkling|treasure|adventure|flying|flew|soared|discovered|look at that|breathtaking').hasMatch(combined)) {
      // 7. EXCITED / WONDER / DISCOVERY (bright wonder while staying clear and slow)
      detected = {
        'style': 'excited',
        'styledegree': '1.9',
        'rate': '-8%',
        'pitch': '+5%',
        'volume': '94%',
      };
    } else if (RegExp(r'hope|hoped|hopeful|dream|wish|believe|promise|promised|someday|one day|tomorrow|sunrise|rainbow|together forever|gentle|peace').hasMatch(combined)) {
      // 8. HOPEFUL / TENDER / INSPIRING
      detected = {
        'style': 'hopeful',
        'styledegree': '1.8',
        'rate': '-12%',
        'pitch': '+2%',
        'volume': '88%',
      };
    } else if (dText.contains('!') || dText.contains('¡')) {
      detected = {
        'style': 'excited',
        'styledegree': '1.7',
        'rate': '-8%',
        'pitch': '+4%',
        'volume': '92%',
      };
    } else {
      // Default friendly conversational pace suited for children
      detected = {
        'style': 'cheerful',
        'styledegree': '1.4',
        'rate': '-12%',
        'pitch': '+1%',
        'volume': '90%',
      };
    }

    return _applyCategoryAndChildPacing(
      emotion: detected,
      characterCategory: characterCategory,
      gender: gender,
      voiceName: voiceName,
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // AGENT 3: THEATRICAL AUDIOBOOK PACING
  // Inserts emotion-sensitive breath pauses between sentences and punctuation.
  // Somber moments linger with heavy pauses; exciting moments stay snappy.
  // ══════════════════════════════════════════════════════════════════════
  static List<Map<String, String>> _agent3AudiobookPacing(List<Map<String, String>> segments) {
    final List<Map<String, String>> paced = [];

    for (final seg in segments) {
      final rawText = seg['text']!;
      final style = seg['style'] ?? 'narration-professional';

      // Clean text for safe XML insertion (escaped ONCE here; _agent4SsmlAssembly preserves it)
      final cleanText = rawText
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll('>', '&gt;')
          .replaceAll('"', '&quot;')
          .replaceAll("'", '&apos;');

      // Sculpt child-clear pauses so young listeners have time to process every sentence
      String textWithPauses;
      if (style == 'sad' || style == 'angry') {
        // Lingering, deliberate pauses
        textWithPauses = cleanText
            .replaceAll(RegExp(r'\.\s+'), '.<break time="520ms"/> ')
            .replaceAll(RegExp(r'!\s+'), '!<break time="420ms"/> ')
            .replaceAll(RegExp(r'\?\s+'), '?<break time="450ms"/> ')
            .replaceAll(RegExp(r',\s+'), ',<break time="240ms"/> ')
            .replaceAll(RegExp(r'…|\.{3}'), '…<break time="600ms"/>');
      } else if (style == 'shouting' || style == 'excited') {
        // Clear, upbeat pauses — still unhurried enough for children to follow
        textWithPauses = cleanText
            .replaceAll(RegExp(r'\.\s+'), '.<break time="380ms"/> ')
            .replaceAll(RegExp(r'!\s+'), '!<break time="320ms"/> ')
            .replaceAll(RegExp(r'\?\s+'), '?<break time="360ms"/> ')
            .replaceAll(RegExp(r',\s+'), ',<break time="190ms"/> ')
            .replaceAll(RegExp(r'…|\.{3}'), '…<break time="450ms"/>');
      } else if (style == 'whispering') {
        // Hushed, careful pauses for stealth and quiet secrets
        textWithPauses = cleanText
            .replaceAll(RegExp(r'\.\s+'), '.<break time="450ms"/> ')
            .replaceAll(RegExp(r'!\s+'), '!<break time="360ms"/> ')
            .replaceAll(RegExp(r'\?\s+'), '?<break time="420ms"/> ')
            .replaceAll(RegExp(r',\s+'), ',<break time="220ms"/> ')
            .replaceAll(RegExp(r'…|\.{3}'), '…<break time="550ms"/>');
      } else {
        // Warm child-comprehension pacing
        textWithPauses = cleanText
            .replaceAll(RegExp(r'\.\s+'), '.<break time="420ms"/> ')
            .replaceAll(RegExp(r'!\s+'), '!<break time="340ms"/> ')
            .replaceAll(RegExp(r'\?\s+'), '?<break time="380ms"/> ')
            .replaceAll(RegExp(r',\s+'), ',<break time="200ms"/> ')
            .replaceAll(RegExp(r'…|\.{3}'), '…<break time="520ms"/>');
      }

      paced.add({
        ...seg,
        'text': textWithPauses,
      });
    }

    return paced;
  }

  // ══════════════════════════════════════════════════════════════════════
  // AGENT 4: SSML AUDIO ENGINEERING & ASSEMBLY
  // Builds multi-voice SSML document with:
  //   - Certified mstts:express-as emotion styling
  //   - Dynamic styledegree (up to 2.0 for vivid emotions)
  //   - Acoustic prosody modeling: rate, pitch, volume
  //   - Natural speaker transition pauses
  // ══════════════════════════════════════════════════════════════════════
  static String _agent4SsmlAssembly(List<Map<String, String>> segments) {
    final StringBuffer ssml = StringBuffer();
    ssml.writeln("<speak version='1.0' xml:lang='en-US' xmlns='http://www.w3.org/2001/10/synthesis' xmlns:mstts='https://www.w3.org/2001/mstts'>");

    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final voice = seg['voice']!;
      final rawText = seg['text']!;
      final style = seg['style']!;
      final rate = seg['rate']!;
      final pitch = seg['pitch']!;
      final styledegree = seg['styledegree'] ?? '1.5';
      final volume = seg['volume'] ?? '90%';

      // rawText is already XML-escaped with <break .../> tags inserted by _agent3AudiobookPacing
      final String cleanText = rawText;

      ssml.writeln("  <voice name='$voice'>");
      // Add generous speaker transition pause so children clearly distinguish voices
      if (i > 0) {
        ssml.writeln("    <break time='380ms'/>");
      }
      ssml.writeln("    <mstts:express-as style='$style' styledegree='$styledegree'>");
      ssml.writeln("      <prosody rate='$rate' pitch='$pitch' volume='$volume'>");
      ssml.writeln("        $cleanText");
      ssml.writeln("      </prosody>");
      ssml.writeln("    </mstts:express-as>");
      ssml.writeln("  </voice>");
    }

    ssml.writeln("</speak>");
    return ssml.toString();
  }
}
