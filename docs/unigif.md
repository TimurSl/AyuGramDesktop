# UniGIF integration

Ported from the Retrogram (Android) feature track. When enabled, the GIF panel
shows a self-hosted [UniGIF](https://github.com/TimurSl/unigif) library instead
of Telegram's GIF bot, "Save to GIFs" becomes "Add to UniGIF", and a fourth
tab, **Videos**, shows the library's videos, which are sent with their sound.

## Setup

Settings → Chats → UniGIF: turn it on, enter the server URL and an API key,
then use "Test connection". The key needs `read` and `upload`; `delete` is
optional and only enables "Delete from UniGIF". Without a URL and a key the
panel behaves as before.

The key is stored in `tdata/ayu_settings.json` like the other AyuGram
settings, in plain text. An `http://` URL sends it unencrypted (the settings
screen warns about this).

## Behaviour

- Panel: the home list is the library sorted by use (`sort=used`); typing
  searches the library (`q=` as typed: words are AND-ed hashtags, the last word
  is a prefix, `-word` excludes). Pages load on scroll via `next_cursor`.
  Telegram's saved GIFs are hidden while UniGIF is on, not deleted.
- Sending: the MP4 is downloaded once to `tdata/ayu/unigif/<id>.mp4`, then sent
  through the normal file path, so it goes out as a looping GIF and respects
  reply, silent and scheduled sends. `POST /gifs/{id}/use` is pinged after.
  Nothing is added to Telegram's saved GIFs.
- Videos tab (Emoji · Stickers · GIFs · Videos): the same panel, listing
  `kind=video` items (UniGIF servers with video support); the GIF tab asks for
  `kind=gif`. Items of the other kind are dropped on the client too, so a
  server from before videos shows its GIFs in the GIF tab and nothing in
  Videos. Tiles play the silent `preview_mp4`; sending downloads the full MP4
  (with its AAC sound) to the same cache and sends it through the normal file
  path, which sends a file with an audio track as a video, not a GIF. The tab
  is created with the panel when UniGIF is on, so turning UniGIF on or off
  shows or hides it from the next panel (a restart at the latest). A remembered
  Videos tab falls back to Emoji when the tab is not there. In chats where
  videos are restricted the tab shows Telegram's restriction text.
- Add a video: message context menu on a video → "Add to UniGIF as video"
  downloads it into `tdata/ayu/unigif/upload_<document id>.mp4` (straight to a
  file, not into memory) and uploads it with `kind=video`, deleting the
  temporary file afterwards. When the server keeps it as a GIF (an existing
  GIF with the same bytes, or a server from before videos) a toast says so.
- Add: message context menu → "Add to UniGIF" uploads the document with
  `source=telegram&source_id=<document id>&wait=0`, and reports "already in
  your library" for a duplicate.
- Delete: right-click a library tile → "Delete from UniGIF" (moves it to the
  server's trash). Shown only when `/me` reported the `delete` scope.
- Media URLs are fetched without the key. API calls never follow redirects.

## Where it hooks into upstream code

`ApiWrap::sendInlineResult` (one early branch), `GifsListWidget` (mode flag,
data source, selection, context menu), `ChatHelpers::AddGifAction` and the two
message context menus (label and action), and `RecentInlineBots::bump` (ignores
non-bots). Everything else is under `ayu/features/unigif/`.

## Status

Written without a build: the repository's libraries are not available where it
was written. `ayu/features/unigif/unigif_client.cpp`, `unigif_query.cpp` and
`unigif_config.cpp` were compiled with Qt 6.4 and exercised against a mock
server (auth header only on API calls, query encoding, paging, upload, delete,
download, 429 back-off, error mapping). Everything that touches Telegram
internals (panel, send, add, settings screen, lang strings) has only been read
against the existing code and still needs a real build and a manual pass.

Videos: `unigif_client.cpp` (the `kind` parameter on list and add, parsing
`kind` / `has_audio`, the client-side kind filter) was compiled with Qt 6.4 and
run against a real unigif server with video support. The tab, the context menu
action and the video download were only read against the existing code. Sent
videos stay in the `tdata/ayu/unigif/` cache like sent GIFs, which takes more
space for videos.

Not implemented compared with Retrogram: the hashtag suggestion chips under the
search field, and the "Newest" list. Captions on UniGIF sends are not offered.
The other places that search the GIF bot (story editor, photo picker) are
unchanged.
