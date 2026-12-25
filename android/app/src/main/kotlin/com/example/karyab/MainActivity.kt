package com.example.karyab

import io.flutter.embedding.android.FlutterActivity

// Phase 31 (CEO rule 2026-12-25): the app never looks for voices
// installed on the phone. The Phase 28 offline device-TTS channel
// was removed; voice comes from prerecorded clips in the app and,
// for dynamic texts, Azure when configured.
class MainActivity : FlutterActivity()
