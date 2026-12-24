import 'package:flutter_email_sender/flutter_email_sender.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 28 (CEO phone test): job and Ausbildung applications get the
// same sending experience as Official Letters. Before, the application
// flow used the share sheet (which cannot set a recipient, so the
// company email the user typed never appeared in Gmail's To field and
// had to be pasted by hand) or a mailto link (recipient yes, but
// mailto cannot carry the CV/cover-letter attachments).
//
// Now both flows compose through flutter_email_sender, exactly like
// OfficialLetterMailer: the user's own mail app opens with recipient,
// subject, body and the PDF attachments already filled in, and the
// user just presses Send. The plugin call sits behind an injectable
// function so the email construction is unit-testable.
// ─────────────────────────────────────────────────────────────────────────────

typedef ApplicationEmailSendFn = Future<void> Function(Email email);

enum ApplicationSendOutcome {
  /// The mail app opened with recipient + attachments filled in.
  composed,

  /// The plugin could not compose; the caller runs its fallback
  /// (share sheet / mailto) and tells the user honestly.
  fallback,
}

class ApplicationMailer {
  final ApplicationEmailSendFn _sendFn;

  ApplicationMailer({ApplicationEmailSendFn? sendFn})
      : _sendFn = sendFn ?? FlutterEmailSender.send;

  /// The email exactly as the mail app will receive it. Recipient is
  /// trimmed; empty attachment paths are dropped.
  static Email buildEmail({
    required String recipient,
    required String subject,
    required String body,
    required List<String> attachmentPaths,
  }) {
    return Email(
      body: body,
      subject: subject,
      recipients: [recipient.trim()],
      attachmentPaths: [
        for (final path in attachmentPaths)
          if (path.trim().isNotEmpty) path,
      ],
      isHTML: false,
    );
  }

  Future<ApplicationSendOutcome> compose({
    required String recipient,
    required String subject,
    required String body,
    required List<String> attachmentPaths,
  }) async {
    if (recipient.trim().isEmpty) return ApplicationSendOutcome.fallback;
    try {
      await _sendFn(buildEmail(
        recipient: recipient,
        subject: subject,
        body: body,
        attachmentPaths: attachmentPaths,
      ));
      return ApplicationSendOutcome.composed;
    } catch (_) {
      return ApplicationSendOutcome.fallback;
    }
  }
}
