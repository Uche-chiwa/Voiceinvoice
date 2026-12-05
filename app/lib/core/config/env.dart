/// Build-time configuration, passed with `--dart-define-from-file=env.json`.
/// See env.example.json. AI provider keys never live in the app — they are
/// Supabase Edge Function secrets.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  /// The AI features (voice-parse, ai-summary Edge Functions). Off unless
  /// `AI_ENABLED` is `true` in env.json: they need paid Anthropic credit, and
  /// the app does everything on the device without them.
  static const aiEnabled = bool.fromEnvironment('AI_ENABLED');

  static bool get hasAi => hasSupabase && aiEnabled;

  /// Better voice: recordings are written down by Groq's Whisper (free
  /// tier) via the voice-transcribe Edge Function. Off unless
  /// `VOICE_AI_ENABLED` is `true`; the phone's own dictation is used then.
  static const voiceAiEnabled = bool.fromEnvironment('VOICE_AI_ENABLED');

  static bool get hasVoiceAi => hasSupabase && voiceAiEnabled;
}
