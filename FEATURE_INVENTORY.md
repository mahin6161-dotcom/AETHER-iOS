# AETHER iOS Feature Inventory

## Catalogue Features

### YouTube Music Integration
- [x] **Guest browsing** — Browse YouTube Music catalogue without sign-in
  - Home page with chips (Explore, Charts, Moods & Genres, New Releases)
  - Country-specific charts
  - Podcasts category
  - Moods & genres navigation
  - Albums, artists, playlists sections
  - Search functionality
  - Radio generation from seed
  - Lyrics access

- [x] **Signed-in features** — YouTube Music account features
  - Liked songs sync
  - Playlist sync (three-way merge)
  - Personalised recommendations
  - Uploaded music library

- [x] **Song metadata**
  - Title, artist, album
  - Track number, disc number
  - Release year, duration
  - Written by, composer credits

- [x] **Album artwork**
  - Square static images
  - Looping videos (music videos)
  - Community-sourced artwork
  - Apple's public pages artwork

- [x] **Artist information**
  - Artist name with own lettering
  - Portrait image
  - Looping artist film
  - Discography browsing

- [x] **Album browsing**
  - Album tracks list
  - Official videos identification
  - Video songs within albums

### Local Audio Library
- [x] **FLAC playback** — Lossless audio up to 24-bit/384 kHz
  - Software decoder fallback (avoid Samsung decoder bugs)
  - Bit-perfect path where available
  - Metadata parsing (Vorbis comments)

- [x] **ALAC playback** — Apple Lossless
  - Gramophone decoder port or native decoder
  - 16-bit on speaker, 24-bit where supported

- [x] **WAV playback** — Uncompressed audio
  - 16-bit on phone speaker
  - 24-bit where supported

- [x] **Folder browsing** — Navigate by folders on phone
  - MediaStore → PHAsset + URL relationships
  - Folder selection UI
  - Kept songs per folder

- [x] **Full library search**
  - Songs, albums, artists, folders
  - Search across all sources (YouTube + local)
  - Priority: local files first, then YouTube copy

- [x] **Keep/Offline functionality**
  - Keep songs as files in Music/AETHER/Artist - Title.opus
  - Media3 download store keyed by track id
  - Kept files hidden from "On this phone"
  - Automatic cleanup when deleted from file manager

- [x] **Full-text search** on local library
  - Song title, artist, album
  - Metadata fields (year, composer, etc.)
  - Search results across all sources

### Playback Engine
- [x] **Play/pause** — Basic transport controls
- [x] **Seek** — Seek to any position in track
- [x] **Queue management**
  - Add to queue
  - Reorder queue
  - Clear queue
  - "Up next" behavior

- [x] **Crossfade** (2, 4, 6, 8, 12 seconds, off by default)
  - Equal-power crossfade curves (cos and sin)
  - Second, silent player for outgoing song
  - No crossfade between album tracks (if they run into each other)
  - No crossfade during bit-perfect DAC playback
  - Pause/skip/seek ends crossfade
  - 4-second lead-in for outgoing song

- [x] **Gapless playback**
  - No silence between tracks when possible
  - `AVAudioEngine` `prepare()` configuration
  - Kept songs transition handling

- [x] **Automix** (Settings ▸ Sound, off by default)
  - DSP-based transitions (crossfade + speed adjustment)
  - Track analysis (tempo, beat grid, energy, phrases, key, mix points)
  - DJ-assisted or plain crossfade modes
  - Phrase- and bar-aligned windows
  - Style options: equal-power, filter sweep, bass handoff, bass swap, echo out, vocal overlap
  - Controller: incoming player at cue, handoff mid-blend, phase lock
  - `CrossfadeController` with fader/echo/nudge filters
  - Tempo nudge: ±15% while silent
  - Cover morph during mix
  - "Automixing" badge on Now Playing dial ring

- [x] **Speed control** — Media3 Sonic or manual
  - `setEnableAudioOutputPlaybackParameters`
  - 1.5x buffer sizing (not Media3's 8x)
  - Flush processors before speed change
  - Click prevention at phase-lock points

- [x] **Sleep timer** (presets: 5 min to 12 h, or "after this song")
  - Background task with deadline
  - Service pause on deadline pass
  - "After this song" with queue move/repeat

- [x] **Gapless detection**
  - No gap between tracks from same album
  - Crossfade behavior around album boundaries

### Equaliser
- [x] **10-band graphic EQ** → Ported to parametric with more bands
  - Android 10-band → iOS parametric bands
  - Same frequency response where possible

- [x] **Parametric EQ** — Fully parametric filters
  - Peak (PK/PEQ) filters
  - Low shelf filters
  - High shelf filters
  - Low-pass filters
  - High-pass filters

- [x] **39 headphone profiles** — Measured correction curves
  - AirPods Max, AirPods Pro
  - Sennheiser, Sony, Marshall, Bose models
  - Import from AutoEq, squig.link, Equalizer APO, Wavelet formats
  - `eq_headphones.json` app profiles

- [x] **Imported EQ profiles**
  - `EqText.parse()` — AutoEq format
  - Peace Equalizer format
  - squig.link format
  - User-provided .txt profiles

- [x] **Preamp control** — ±12 dB or ±24 dB gain
  - Overall gain stage after all filters
  - Clipping protection guard

- [x] **Clipping protection** — Automatic gain reduction
  - Lower everything by curve's highest point
  - Boost can't clip: `peakDb()` guard
  - Each sample passes through untouched when nothing switched on

- [x] **Zero tuning** — "Flat" profile passes through unchanged
  - When no tuning selected, all samples pass through unchanged
  - `shaping` Boolean: `filters.any { ... }`

- [x] **EQ curve visualization**
  - Logarithmic 20 Hz to 20 kHz frequency axis
  - dB gain at each point
  - Drawable FloatArray from `EqMath.curve()`

- [x] **Headphone profile switching**
  - Real-time EQ application
  - Profile memory across launches
  - Default profile selection

- [x] **Import EQ from files**
  - `EqText.read()` parser
  - Never throws: every number kept within sensible range
  - Profile name, kind (tuning, headphones, imported), detail

### Lyrics
- [x] **Synchronized lyrics** — Word-level timing
  - Seven libraries at once: lrc.red, BiniLyrics, BetterLyrics, LyricsPlus, Unison, LRCLIB, KuGou
  - Word timing beats line timing
  - Among alike answers, earlier library wins
  - 7 s timeout before taking best available

- [x] **Word-level highlighting** — As song plays
  - Each word lights as it's sung
  - Edge feathered 30 dp ahead of singing
  - Held note glowing on current line

- [x] **Constellation visualization**
  - Lyrics as "night sky of constellations"
  - Poetic, non-linear display
  - Implemented when timing data exists

- [x] **Romanisation** — Korean, Chinese, Japanese → Latin letters
  - Korean: Revised Romanization (liaison, nasals, ㄹ beside ㄴ and ㄹ, ㅎ's aspiration)
  - Chinese: pinyin with tones via ICU (`Han-Latin`)
  - Japanese: Hepburn romanization (Hiragana-Latin, Katakana-Latin)
  - Japanese with kanji: not romanised (needs dictionary)
  - Phrase = word in model, character = star on screen

- [x] **Scripts support** — Urdu, Hindi, Korean, Chinese, Japanese
  - Shaped whole from system font
  - Right-to-left scripts handled
  - Not taken: PaxSenix, Musixmatch (token borrowing)

- [x] **Lyric libraries switchable** — User preference
  - On/off in Welcome or Settings
  - Default: LRCLIB enabled
  - Fallback: service's own words (estimated pacing)

- [x] **Lyrics on TV** — Optional setting
  - "Lyrics on the TV" setting
  - Remote OK key to toggle
  - Same view as phone lyrics

- [x] **Lyrics providers** — Seven switchable libraries
  - lrc.red
  - BiniLyrics
  - BetterLyrics
  - LyricsPlus
  - Unison
  - LRCLIB
  - KuGou

- [x] **TTML parsing** — Hardened DOM parser
  - No doctype, no external entities
  - Read with hardened DOM parser

### Settings
- [x] **Playback settings**
  - Crossfade length: 2, 4, 6, 8, 12 s, off
  - Automix: on/off
  - Speed control: normal, 1.5x, etc.
  - Sleep timer: presets + "after this song"
  - Repeat: off, repeat-one, repeat-all
  - Shuffle: options, algorithms

- [x] **Audio settings**
  - Equalizer: on/off, profile selection
  - Headphone profile selection (39 models + import)
  - Bit-perfect: on/off (USB DAC settings)
  - Bit depth/sample rate reporting (measured, not guessed)
  - ReplayGain: off, by song, by album (Gramophone port)
  - Sound Check equivalent (gain compensation)

- [x] **Source management**
  - YouTube Music guest/sign-in
  - Local files (Files app import)
  - Custom addon sources (open protocol)
  - Source fallback ordering
  - Quality settings per source

- [x] **Lyrics providers**
  - Seven switchable providers
  - On/off per preference
  - LRCLIB enabled by default
  - Romanisation option

- [x] **Appearance**
  - Light/dark mode (following system)
  - Glass intensity/frost level
  - Accent color from album art
  - Halftone statue figure selection
  - Statue morph speed control

- [x] **Privacy**
  - No analytics, no tracking
  - YouTube sign-in sealed with Keystore equivalent
  - Opt-in playback stats
  - Lyrics sending opt-in (title, artist, album, length only)
  - Artist/album art opt-in setting
  - Song video opt-in per song

- [x] **Storage**
  - Kept songs location
  - Download cache management
  - Preference persistence (SwiftData)

- [x] **About**
  - Version number
  - Licensing (GPL-3.0)
  - Credits acknowledgement
  - Update check (GitHub API, 6h cache)

### Widgets
- [x] **2×2 Widget** — Small home screen widget
  - Cover going out to black in rings around Now Playing keys
  - Play key (lit when playing, dark when paused)
  - Now Playing smoothstep over half widget height, dithered
  - Keys: AETHER glass key (play lit, dial key)
  - Phosphor marks for time/date
  - Partial updates: only keys change, picture updates on new song
  - WidgetState: playback state, artwork, next artwork

- [x] **4×2 Widget** — Large home screen widget
  - Same design as 2×2 but wider
  - Round the right edge's middle: black takes whole panel where words go
  - Round the foot's middle: black takes whole panel
  - Words: Montserrat capitals 600, Now Playing grey for artists
  - Keys as 2×2 design

- [x] **Widget playback state** — While app closed
  - State saved by service, read by widget broadcast thread
  - Partial updates: keys only, no picture sent
  - Play key turns at tap (`WidgetActions.showPlaying`)
  - Next drawing turns back if tap didn't take

- [x] **Widget keys** — Play, pause, next, previous
  - Bind MediaController from service
  - Background service refused (iOS limitations)
  - Keys sent before slow cover

- [x] **Widget artwork** — Per-song picture
  - One picture per song and size
  - Cover going out to black in rings around keys
  - AETHER's version: rings around keys, not BitChord's blurred band

- [x] **WidgetState** — Playback state model
  - Play/pause status
  - Current artwork (deferred, shared scope)
  - Next artwork (for upcoming song)
  - Keys state (play/pause status)

### Lock Screen & Controls
- [x] **Lock Screen Now Playing**
  - Full artwork with playback controls
  - Progress bar (or dial adaptation)
  - Pause/play, next/previous
  - Audio route selection (Bluetooth, speaker)
  - Persists across launches

- [x] **Control Center playback**
  - Play/pause, next, previous
  - Progress slider
  - AirPlay/Audio routing selector
  - Zero-launch latency

- [x] **Dynamic Island** (where appropriate)
  - Now Playing island = pill itself
  - Island surface = pill's tint (Control glass 40%) deepening into ground by 30%
  - Real pill hidden while island active
  - Song film fades in from pill's cover (first 8% over last 12%)
  - Print flies from pill's cover to its place (kept drawing over everything passed)
  - Pill's own cover over it for first 8%
  - Now Playing parts fade up from 94% to 80% inside island
  - Springs with Apple's bounce (opening 0.5 s at 0.78, closing 0.46 s at 0.72)
  - Song's film or video takes over from print over last fifth of way in
  - Now Playing stays made once open, cuts to nothing when closed (empty clip)
  - What moves by itself in it rests; dial holds its place; fetched content waits until opened

- [x] **Haptic feedback** — On interactions
  - Tick at queue swap
  - Spring into place when let go
  - Long press on song/hadle
  - Mix/handoff feedback

- [x] **Bluetooth audio** — Route management
  - Codec status (LDAC, LHDC, aptX Lossless, SSC UHQ)
  - `getCodecStatus` (Android 14, app-associated headphones)
  - Codec companion one-time dialog
  - Route changes tracking
  - Bluetooth device companion reading

- [x] **USB DAC routing**
  - Bit-perfect mode (Android 14)
  - Audio format passthrough
  - DAC volume control

- [x] **AirPlay-compatible audio routing**
  - Available via `AVAirPlayReceiverController` or similar
  - Quality reporting (measured format)

- [x] **Files app import**
  - `UIDocumentPicker` for audio files
  - FLAC, ALAC, WAV, M4A support
  - Copy to `Music/AETHER/Artist - Title.opus` structure
  - Hidden from "On this phone" after keep

- [x] **Share sheet**
  - Share songs, albums, playlists
  - M3U, CSV export formats
  - Spotify link paste
  - Link checked against local song matching

### Search
- [x] **Search songs** — YouTube Music catalogue
  - Search by title, artist, album
  - Fails soft: never throw on parser failure
  - Match by id (`YouTubeMusic.timed`)
  - Length only for top result; rest from `music/get_queue`

- [x] **Search artists**
  - Artist name with own lettering
  - Portrait/looping film
  - Discography browsing

- [x] **Search albums**
  - Album by title and artist name
  - Public page header with cover (square looping film)
  - iTunes search API (no bundled sources)

- [x] **Song metadata** in search results
  - Title, artist, album
  - Track number, disc number
  - Duration, year
  - Written by, composer

- [x] **Album artwork** in search
  - Square static images
  - Looping videos
  - Community-sourced matching

### Metadata Management
- [x] **ID3 tags** — FLAC, M4A metadata
  - Vorbis comments (FLAC): `©title`, `©artist`, `©album`, `©date`, `©tracknumber`, `©genre`
  - ID3 (M4A): `©nam`, `©ART`, `©alb`, `©day`, `trkn`, `©lyr`, `covr`
  - `Mp4Tags` moov/udta/meta/ilst layout

- [x] **Metadata caching** — Local storage of fetched metadata
  - Per-song cache
  - Quick album art loading
  - Reduced network calls

- [x] **Exact copy matching** — For custom sources
  - Same title identity + version markers both ways
  - Same edition (explicit/clean never cross)
  - Shared artist, no stranger featured
  - Both lengths known, within 2.5 s
  - Remaster on one side only from same album
  - 5 s budget across all addons
  - First copy plays, chosen once per play
  - Miss remembered 30 min, refused copy 10 min
  - Addon rest after 2 failures

- [x] **Sync plan** — Playlists in step with YouTube Music
  - Three-way merge (phone, YouTube, last agreed)
  - Per-list `playlist-sync.json` (account id + nothing else)
  - Key turned on/off
  - Phone signed in + online (at start, on return)
  - List page opens (if not last minute)
  - 2 s after a change here
  - One list at a time
  - Order not merged: other side's songs at end in their order

- [x] **ReplayGain** — (Gramophone port, planned)
  - Settings ▸ Sound: off, by song, by album
  - Gramophone native compressor not ported
  - Gain held to song's own peak
  - Two guards: unreadable tags → leave song alone, no tag → raise ≤15 dB

- [x] **Version/metadata consistency**
  - Kept files written out with correct tags
  - AAC as M4A with iTunes tags
  - Opus kept as `Music/AETHER/Artist - Title.opus`
  - Tag packet: larger than a page continues over pages
  - Header rebuilt (YouTube's fragmented copies)

### Queue Management
- [x] **Up Next** — Queue during mix
  - Song being brought in playing on standby player
  - Dimmed, "Mixing in", no handle
  - Nothing dropped in front
  - Handoff: incoming player takes whole queue as listener left it
  - `reconcileQueue` — reconcile with BitChord carried only appended moves/removals

- [x] **Automix state** — `AutomixState.incoming`
  - Song already playing on standby player
  - Up Next holds it (dimmed, "Mixing in")
  - No handle, nothing in front
  - At handoff: incoming player takes whole queue

- [x] **Song-came-round-again** — Never mixed into itself
  - Repeat-one: Media3 drains and makes again at loop
  - Repeat-all: guarded only by BitChord (single repeat)
  - Others: mixed into itself, second time under blend's filters (stutter possible)
  - Plain repeat not touched

- [x] **Queue carried during mix**
  - Incoming song already playing on standby player
  - Up Next holds it (dimmed, "Mixing in", no handle)
  - Nothing can be dropped in front
  - At handoff: incoming player takes whole queue as listener left it

- [x] **Haptic tick** at each queue swap
  - Spring into place when let go
  - Long press on song/hadle

- [x] **Suggestions** — Next track suggestions
  - BitChord's web AutoMix by key and tempo (`selector.ts`)
  - AETHER's not measured before fetch (not taken)
  - Radio from playing song

### Home Screen Features
- [x] **Halftone statue** — 12 antique figures
  - Behind Listen page
  - Halftone printing (lattice and tone)
  - 9-second cycle: each dot lifts, crosses, lands as part of next god
  - Face arrives last
  - Mesh: one quad per visible dot (Android 14)
  - Dots ranked by brightness in 24 equal shares
  - Within share: paired by rank between two prints
  - Off-screen layer (`CompositingStrategy.Offscreen`) while moving
  - 40 ms frame time (measured)
  - Built off main thread, one uniform + one draw call per frame
  - Dots use halftone's lattice and tone; prints hand over without jump

- [x] **Particle-based dot morphing** — Statue reassembly
  - Every 9 s: dots lift, cross screen, land as next god part
  - Face arrives last in 9 s cycle
  - Hilt/Sculpture/Plaza etc. as the 12 figures

- [x] **Animated artwork** — Album cover motion
  - Cover gives way to film in full colour fading along arc
  - Slow connection: cover stays static
  - Film fades along arc following dial

- [x] **Glass navigation** — Tab bar and transitions
  - Single glass material: tab bar's glass never changed
  - Everything else made from it: pills, keys, sheets
  - `GlassWeight.Control` equivalent: tab bar's own glass
  - Dragged selector's clear lens (`GlassWeight.Key`)
  - Sheets same glass with deeper frost (`Pane`)
  - Glass on page samples nothing; draws lens rim (`drawLensRim`)
  - Label plain spaced capitals (`Strapline`), never capsule

- [x] **Type by role** — Role-based typography
  - Pinyon Script for names of pages/wordmark (capitals)
  - EB Garamond for section headings and reading
  - Montserrat capitals for names of things (tracks, settings, menu entries)
  - JetBrains Mono only where characters are pictures
  - Artist's own lettering where Apple Music has it

- [x] **Minimalist composition** — Spacing and layout
  - Carefully designed spacing
  - Black background (#000)
  - White and silver typography
  - Only music's own colour on screen

- [x] **Smooth gestures** — Navigation gestures
  - Swipe back (predictive)
  - 1:1 from left edge (iOS swipe back)
  - Android gesture by default, iOS transitions as switch
  - One switch in Pages.kt turns into same transitions

- [x] **Glass playlist folders** — Folder navigation
  - Folder's page slides in like any page
  - Folder flies on top from its place to page's head, opening as it goes
  - Back: second touch or back gesture turns with speed had
  - Folder found by page and name (`SlotKey`: key + per-copy number)
  - Never by coordinates when touched
  - Place read while flying frame (in layer's block, pre-layout)
  - Trails scroll by a frame, shakes when touched
  - While page flies home, page comes back (`Navigator.open` revives)
  - Drag on page on its way out scrolls coming-back page
  - Page stays off-screen until finger lifts
  - One page at a time: asked while top page > 1/10 off ignored
  - Page's rows made 3 a frame from second frame
  - Screen worth there while page mostly off to right

### Now Playing Screen
- [x] **Full-screen artwork** — Album cover
  - Primary colour source for screen
  - Fades to black (#000) at edges
  - Cover as itself: square and whole, 4:5 print ratio

- [x] **Circular playback dial** — Instead of progress bar
  - Arc of fine marks and red needle
  - User "takes in hand"
  - Dial inner ring brighter where mix will be
  - During Automix: cover goes up as dots of incoming song's colour, comes down as next one's
  - Following blend's progress frame by frame (incoming player's clock)
  - Dial's mark of mix glides to new plan, comes up where it appears, fades where it goes (`ClockDial` `MixArc`)
  - Now Playing grows out of mini player as Dynamic Island grows
  - Pill itself is the island (rounded rectangle from pill's bounds)
  - Surface = pill's tint (Control glass 40%) deepening into ground by 30%
  - Glass's lit rim along edge until screen
  - Real pill hidden while it's up
  - What's written on pill rides its top edge (12%)
  - Print itself flies from pill's cover to its place (kept drawing over everything passed)
  - Pill's own cover over it for first 8%
  - Now Playing's parts fade up from 94% to 80% inside island, always inside
  - Springs with Apple's bounce (opening 0.5 s at 0.78, closing 0.46 s at 0.72)
  - Past the pill on way back, pill takes it a little smaller and settles (`Growth.squash`)
  - Song's film or video takes over from print over last fifth of way in
  - Now Playing stays made and in picture once there's a song, cut to nothing while down (empty clip)
  - Closed: what moves by itself in it rests, dial holds its place, fetched waits until opened

- [x] **Album film transitions** — Cover fading to film
  - Album has a film (music video)
  - Cover gives way to it in full colour
  - Fading along arc that follows dial
  - On slow connection: cover stays static

- [x] **Play/pause** — Transport controls
  - Central play/pause button
  - Now Playing area

- [x] **Previous/next** — Track navigation
  - Skip to previous track
  - Skip to next track

- [x] **Queue** — Access queue from Now Playing
  - View and manage queue
  - Carry during mix behavior

- [x] **Shuffle** — Shuffle mode
  - Shuffle on/off
  - Shuffle algorithms

- [x] **Repeat** — Repeat modes
  - Repeat off, repeat-one, repeat-all

- [x] **Crossfade** — Crossfade settings
  - 2, 4, 6, 8, 12 s, off by default
  - Settings ▸ Sound

- [x] **Lyrics access** — Open lyrics from Now Playing
  - Tap lyrics key
  - Full lyrics view with synchronization

- [x] **Audio information** — Format details
  - Measured sample rate (never guessed)
  - Bit depth (never unverified)
  - Format: FLAC, ALAC, WAV, M4A, Opus
  - Report only what decoder measured or path confirmed

### Library Screen
- [x] **Songs** — Song list view
  - Song card with title, artist, album
  - Duration, options menu

- [x] **Albums** — Album list view
  - Album card with cover, track count
  - Offline kept songs per album
  - Shelf "more" opens whole (folders and all)

- [x] **Artists** — Artist list view
  - Artist card with own lettering, portrait
  - Own lettering where Apple Music has it
  - Public page portrait/film

- [x] **Folders** — Folder navigation
  - `core:model` `Folders.kt` equivalent
  - From PODIUM's `LocalMusicSource`, `FolderSelection`
  - Folder tree view
  - Kept songs per folder
  - Folder follows closest choice at or above it
  - App audio out to begin with

- [x] **Playlists** — Playlist list view
  - Playlist Summary with createdAt/updatedAt
  - Listener's saved row times (`Library.savedPlaylistTimes`)
  - Or when songs were first kept (`PlaylistSnapshots.Snapshot.keptAt`)
  - Playlist shelf "more" opens whole

- [x] **Liked music** — Liked songs view
  - Account's liked songs
  - Sync with YouTube Music (opt-in)

- [x] **Recently played** — Recently played songs
  - Track order: newest first
  - Profile stats from most played

- [x] **Offline music** — Kept/kept songs
  - Kept songs as files in `Music/AETHER/Artist - Title.opus`
  - Media3 download store keyed by track id
  - Kept songs hidden from "On this phone"
  - Keep sync: every 6 hours on unmetered networks
  - Only additions: removal not brought back

### Equalizer Screen
- [x] **Frequency controls** — Parametric bands
  - Frequency (Hz) selector
  - Gain (dB) selector
  - Q factor selector
  - Filter type: Peak, LowShelf, HighShelf, LowPass, HighPass

- [x] **Presets** — EQ preset selection
  - Flat, Bass, Warm, Vocal, Bright, Loud, Soft
  - User-saved presets
  - Import from AutoEq/Wavelet

- [x] **Custom EQ** — User-drawn curve
  - Point-based curve editing
  - `EqText.parse()` imported profiles
  - Save user presets

- [x] **Presets management** — Save/load user presets
  - Named presets
  - Delete user presets
  - Export/import preset files

- [x] **Preamp** — Overall gain stage
  - ±12 dB or ±24 dB
  - After all filters, before output
  - Clipping protection interaction

- [x] **Headphone profiles** — 39 model selection
  - AirPods Max/Pro
  - Sennheiser, Sony, Marshall, Bose
  - Import from AutoEq, squig.link, etc.
  - `eq_headphones.json` built-in profiles

- [x] **Correction graphs** — Visual EQ curve
  - Logarithmic frequency axis
  - dB gain at each point
  - Compare selected profile vs. flat

- [x] **Reset and save** — Profile management
  - Reset to "Flat"
  - Save current as user preset
  - Export profile as text

### Downloads Management
- [x] **Keep/Save songs** — Offline functionality
  - Written to `Music/AETHER/Artist - Title.opus` via media store
  - `IS_PENDING` until whole
  - No permission needed for AETHER's own files
  - YouTube's Opus: WebM → Ogg packet conversion
  - Tag packet: larger than a page continues over pages
  - Header rebuilt (YouTube fragmented)
  - Older layout chunk offsets move with it
  - File can't tag safely → goes out as-is
  - Cover: always JPEG or PNG (redrawn if needed)

- [x] **Kept files** — Hidden from "On this phone"
  - Media store `IS_PENDING` flag
  - File manager shows none for any format
  - Let go after copy confirmed
  - Song takes its room once let go
  - Can't be written out → stays in keep, plays from there
  - 1.0 keeps written same way

- [x] **Keep sync** — Sync with YouTube Music
  - Key per playlist/liked songs
  - On: two copies kept as one
  - Changes merged: gained/lost by both sides
  - Every 6 hours on unmetered networks
  - Only at start and on returning
  - List page opens (if not last minute)
  - 2 s after a change
  - One list at a time
  - Only additions: removal not brought back
  - Name read as before = sent again (account lagging)

- [x] **Download cache** — Stream cache keyed by song+quality
  - `ChunkedDataSource` port
  - Per-client range sizes (`rangeBytesFor`)
  - googlevideo paced to ~15.5 kB/s (whole track) or 5.7 MB/s (2 MB ranges)
  - Sequential ranges (like BitChord's)
  - LastWeek can run few ranges at once (would replace Media3 downloader)

- [x] **Keep service** — Background progress
  - Runs in background
  - Progress visible
  - Per-song keep status

### Profile Statistics
- [x] **Most played artists** — Deck to throw aside
  - Computed from listening history
  - Shown from first song
  - Time: lengths of songs played past first half-minute
  - Genres: iTunes `primaryGenreName`
  - Kinds of song from titles

- [x] **Listening history** — Profile computation
  - Pure computation from phone
  - Shown to nobody else
  - Genres from titles
  - Kinds of song from titles

- [x] **Card** — Profile card visualization
  - Fixed density: always 1080 × 1920
  - Captured from graphics layer
  - Shared through `FileProvider` copy
  - Saved through media store

- [x] **First song** — Profile starts from first song played
  - Time from first song's past half-minute
  - Not a stopwatch

### Code Quality & Principles
- [x] **No fake content** — No placeholder content, no button without action
- [x] **Quality measured, never claimed** — "Lossless"/"Hi-Res" only when measured
- [x] **Open media only** — Custom sources play unencrypted streams listener adds
- [x] **No analytics, no tracking** — No telemetry or crash SDKs
- [x] **No dead ends** — Every feature has real implementation or honest limitation
- [x] **GPL-3.0 compliance** — Ported files keep notices; third-party notices kept
- [x] **No secrets in code or git** — Sessions sealed at rest

## API Mapping Reference
*(See IOS_ARCHITECTURE.md for detailed Android→iOS API mappings)*