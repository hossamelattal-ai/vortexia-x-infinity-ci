# VORTEXIA X INFINITY - the checklist

Every item the doctor sent, one line each, with a box. Recorded 31 December 2026. Order of work is the
block order at the bottom; a box is ticked only when the thing runs in a built APK, never when it is
merely written.

## Refused on purpose (not forgotten, not pending)

- [ ] DRM video (Netflix/Spotify-class, YouTube and Instagram direct download, SAMPLE-AES, Widevine) - refused: a browser built from source without a licence server cannot obtain those keys. Supported instead: plain HLS with AES-128, progressive MP4/WebM/MKV/MOV/FLV, live TS, DASH without DRM.
- [ ] A pinned model name such as `gemini-3.5-flash-lite` - refused: every provider gets an editable model field.
- [ ] One run carrying the whole list - refused: each block is its own run with its own APK.

## Identity

- [ ] The VORTEXIA gold theme stays as built, not an "H" logo.
- [ ] The name stays VORTEXIA, not "H AI".
- [ ] The video folder is `Downloads/VORTEXIA_Videos`.

## 1. The assistant

- [ ] Provider: Gemini (BYOK).
- [ ] Provider: OpenAI (BYOK).
- [ ] Provider: Anthropic Claude (BYOK).
- [ ] Provider: OpenRouter (BYOK).
- [ ] Provider: any custom OpenAI-compatible endpoint (DeepSeek, Groq) (BYOK).
- [ ] A separate key and model per provider.
- [ ] Switching provider in one tap.
- [ ] Streaming replies (SSE).
- [ ] A stop button that keeps the text already received.
- [ ] Automatic retry, three times, on 503 / 429 / 502 / 504, with the state shown.
- [ ] Markdown headings.
- [ ] Markdown bold and italic.
- [ ] Markdown lists.
- [ ] Markdown quotes.
- [ ] Code cards in LTR with a copy button.
- [ ] Pull the page text into the conversation.
- [ ] Capture the selected text to explain or translate it.
- [ ] Ask from the address bar with a leading `?`.
- [ ] "Ask VORTEXIA" from any app through `PROCESS_TEXT`.
- [ ] "Ask VORTEXIA" from any app through `SEND`.
- [ ] Attach a screenshot of the page to the AI.
- [ ] Attach images from the phone.
- [ ] Attach a PDF from the phone, up to 8 MB.
- [ ] Attach a `.pdf` link that is open in a tab.
- [ ] In-place translation under each paragraph with a gold bar.
- [ ] Custom quick-command buttons defined in settings.
- [ ] A separate conversation history per site, up to 50 sites.
- [ ] An archive list to switch between those histories.
- [ ] Arabic dictation.
- [ ] English dictation.

## 2. Downloads

- [ ] MediaSniffer finds MP4 on the page.
- [ ] MediaSniffer finds WebM.
- [ ] MediaSniffer finds MKV.
- [ ] MediaSniffer finds MOV.
- [ ] MediaSniffer finds FLV.
- [ ] MediaSniffer finds HLS `.m3u8`.
- [ ] MediaSniffer finds live TS.
- [ ] MediaSniffer finds DASH `.mpd`.
- [ ] A download button with a numeric badge in the bottom bar.
- [ ] A manual "paste a link" entry.
- [ ] Quality selection from an HLS variant list.
- [ ] AES-128 segment decryption.
- [ ] Live stream recording with a "stop and save" button.
- [ ] Files land in `Downloads/VORTEXIA_Videos`.
- [ ] Works on Android 8 through 14.
- [ ] `blob:` saved in 512 KB batches.
- [ ] `data:` saved in 512 KB batches.
- [ ] The original file name from the `<a download>` attribute (APK/ZIP out of ChatGPT, Claude, Canva).

## 3. Browsing

- [ ] Bottom address bar.
- [ ] Swipe between tabs.
- [ ] Swipe to refresh.
- [ ] The viewport stops shrinking under the keyboard (IME insets) on sites like ChatGPT.
- [ ] Video fullscreen.
- [ ] Automatic landscape rotation in fullscreen.
- [ ] Single file upload.
- [ ] Multiple file upload.
- [ ] `target=_blank` and external links open in a new tab.
- [ ] Long-press menu for links.
- [ ] Long-press menu for images.
- [ ] Reader mode.
- [ ] Night mode for the web.
- [ ] Desktop mode.
- [ ] Find in page.
- [ ] Save / print PDF.
- [ ] Arabic error page.
- [ ] JS `alert` dialog.
- [ ] JS `confirm` dialog.
- [ ] JS `prompt` dialog.
- [ ] SSL error page.
- [ ] Geolocation permission prompt.
- [ ] Tabs saved and restored automatically.
- [ ] "Close all" button.

## 4. Security

- [ ] API keys encrypted with the Android Keystore (AES-256-GCM).
- [ ] `allowBackup=false`.
- [ ] Backup exclusion rules.
- [ ] Incognito cookie isolation.
- [ ] Fingerprint lock on incognito.
- [ ] Fingerprint lock on settings.
- [ ] Ad blocker with an exception list.
- [ ] Camera permission for sites.
- [ ] Microphone permission for sites.
- [ ] "Clear browsing data" button.
- [ ] R8 with safe rules.
- [ ] No plain-text password left in any build script.
- [ ] Stricter `cleartextTraffic`.

## 5. Background work and the Downloads screen

- [ ] Foreground service with a progress notification for downloads.
- [ ] Foreground service with a progress notification for stream recording.
- [ ] One Downloads screen for every file, not only a notification.
- [ ] DASH (`.mpd`) support.
- [ ] Picture-in-picture.
- [ ] Reading the assistant's replies aloud.
- [ ] Encrypted export of bookmarks.
- [ ] Encrypted import of bookmarks.
- [ ] Encrypted export of quick commands.
- [ ] Encrypted import of quick commands.

## Block order

1. Downloads (the transfer engine, HLS, `blob:` and the Downloads screen are in `layer-extra-9w`; the
   sniffer, quality picker, live recording, DASH and the MediaStore destination remain).
2. The assistant.
3. The assistant inside the page.
4. Browsing.
5. Security.
6. Background work and the unified Downloads screen.
