# Privacy policy: Termailnator (Email Annihilator)

Termailnator is a personal project used only by its developer. It is not offered to the public.

**What it accesses.** With your permission, it reads email in the Gmail account you sign in with (`gmail.readonly`) and sends digest emails from that account (`gmail.send`).

**What it does with it.** Recent emails are sent to Google's Gemini API to be summarized, and the summary is emailed to a fixed address. Email content is not stored, sold, or shared with anyone else.

**What it stores.** A Gmail history id (a sync position, not email content) in Google Cloud Firestore. The OAuth token is kept in Google Cloud Secret Manager. Logs contain operational details such as message ids and errors.

**Revoking access.** Remove Termailnator at https://myaccount.google.com/permissions.

**Contact.** Open an issue at https://github.com/Felixthew/Email_Annihilator/issues.
