# Android → iOS API Mapping

## Audio Framework Mapping

### Media3 / ExoPlayer → AVFoundation

| Android API | iOS Equivalent | Implementation Notes |
|---|---|---|
| `MediaPlayer` / `ExoPlayer` | `AVAudioPlayer` / `AVAudioEngine` | Use `AVAudioPlayer` for simple playback; `AVAudioEngine` for DSP chain, equalizer, automix |
| `setAudioSessionId()` | `AVAudioSession.sharedInstance()` | Configure shared audio session; `.category(.playback)` for music apps |
| `setEnableAudioFloatOutput` | `AVAudioFormat` with `pcmFloat32` | Enable float format; iOS may cap at 16-bit for speaker, 24-bit where supported |
| `setPreferredMixerAttributes` | `AVAudioSession.CategoryOptions .interruptsSpokenAudioMixingInDuck` | Equivalent configuration for music mixing |
| `AudioTrack` (direct) | `AVAudioEngine` node chain | `AVAudioPlayer` for simple; `AVAudioEngine` for direct processing |
| `ExclusiveUsbOutput` | `AVAudioSession` with route sharing | Best effort; iOS shared mixing by nature. USB DAC bit-perfect on iOS 14+ |
| `DirectTrackStream` | `AVAudioEngine` input node | Use as source; format negotiation |
| `InternalDirectStream` / `DirectOutputStream` | `AVAudioEngine` mix | iOS mixing architecture |
| `SignalPath` | Custom reporting struct | Report measured format; never guess sample rate/bit depth |
| `QualityBadge` | `SignalPathReport` struct | Same concept: measured format only |
| `setEnableAudioOutputPlaybackParameters` | `AudioUnitParameter` tempo | Media3 Sonic equivalent; flush processors before change |
| `SpeedSizedBuffer` | Custom buffer sizing | 1.5x not Media3's 8x; flush on speed change |

### LastWave Audio Sinks → iOS Audio Engine

| Android Sink | iOS Equivalent | Notes |
|---|---|---|
| `NativeProcessingAudioSink` | `AVAudioEngine` with `DSPChain` | Port DSP chain line for line |
| `NativeAudioEngine` | `AVAudioEngine` (full) | C++17 DSP → Swift DSP chain |
| `BitPerfectAudioSink` | Custom `AVAudioEngine` node chain | Verify format; iOS may resample |
| `BitPerfectOutput` | `BitPerfectEngine` | Show "Bit-perfect" only while open, no sample rounded |
| `BitPerfectRoutingSink` | `BitPerfectRouting` | Mixer transport setup |
| `ExclusiveUsbOutput` | iOS 14+ USB Audio Class | Limited; DAC sets volume |
| `UsbDacMonitor` | `DACMonitor` | Nearby device detection |
| `DirectOutputStream` | `AVAudioEngine` output | Format negotiation each setup |

### DSP / Audio Processing Mapping

| Android DSP | iOS Equivalent | Notes |
|---|---|---|
| `DspChain` | `DSPChain` Swift port | Equaliser, Automix filters, ReplayGain, meter; float blocks → 16-bit |
| `PrecisionAudioSink` | `PrecisionAudioSink` | Every format decoded to float blocks, run through DSP, encode to float or 16-bit |
| `BitChord's AudioOutputPolicy` | `AudioOutputPolicy` | Phone speaker → 16-bit always; float where available |
| `DirectAudioProbe` | `AudioProbe` | Read route each time decoder/song track set up |
| `OutputRoute` | `OutputRoute` | Per-song/per-track route reporting |
| `LoopMixPort` / `supportsLoopMix` | `LoopMixPort` | AETHER's whole-song resample: 8 s blocks, `BlockResampler` |
| `BlockResampler` | `BlockResampler` | Decode 8 s at a time; each block with filter reach either side; starting on whole step of rate ratio |
| `Polyphase path` | `polyphaseResampler` | Rates without polyphase → decode whole as before |
| `RecentAnalyses` | `RecentAnalyses` cache | 48 usable ones most recently; every failure besides |
| `Pass 1` whole-song decode | `wholeSongDecode` | Decode to mono at container rate; join pieces; resample to 11,025 Hz |
| `OutOfMemoryError` protection | `heapPeakTracking` | 256 MB heap; resample as it decodes (8 s blocks) |
| `AnalysisStore` | `AnalysisStore` | Keep measured song analysis; 48 usable most recently |
| `TrackAnalyzer` — tempo, beat, energy, phrases, key | `TrackAnalyzer` Swift port | Native DSP pass; tempo grid; Beat This! model; open-unmix model for voice |
| `AutomixController` | `AutomixEngine` | Two-player: one has session/audio focus/headphones, other stands by |
| `CrossfadeController` | `CrossfadeController` | Faders, filters, echo; 24 dB/octave sweeps; bass swap; echo out; vocal overlap |
| `TransitionFilterProcessor` | `TransitionFilterProcessor` | 24 dB/octave sweeps; bass swap; echo out; headroom trim |
| `CrossfadeSchedule` / `TransitionPolicy` | `CrossfadeScheduler` | 2-12 s length; equal-power curves (cos, sin) |
| `AutomixAudio` | `AutomixAudio` | Read from kept file, old keep, or stream; 256 MB cache LRU |
| `AudioMeter` / ` meter` | `AudioMeter` pass-through | After equaliser; measure only while copy being lined up |
| `AudioProcessor.StreamMetadata.positionOffsetUs` | `AudioPositionMetadata` | Frame offset since stream start |
| `SpeedSizedBuffer` | `playbackSpeedBuffer` | 1.5x not 8x; drain/restrict every change; flush processors |
| `AudioOutputPolicy` | `audioOutputPolicy` | Speaker: 16-bit always; float where available directly |
| `BitChord's loop mix` | `LoopMixEngine` | Two songs looped; tempo walks; needs precise audio sink; not built: falls back to blends |
| `OnNowPlayingdow` inner ring brighter | `dialInnerRingBrightness` | During mix; cover goes up as dots of incoming song colour, comes down as next one's |

### Equaliser Math Mapping

| Android `core.model.Equaliser` | iOS Equivalent | Notes |
|---|---|---|
| `EqFilter` data class | `EqFilter` Swift struct | Same fields: shape, hz, gainDb, q |
| `EqProfile` data class | `EqProfile` Swift struct | Same fields: id, name, kind, filters, group, detail |
| `EqShape` enum | `EqShape` enum | Peak, LowShelf, HighShelf, LowPass, HighPass |
| `EqKind` enum | `EqKind` enum | Tuning, Headphones, Imported |
| `EqMath.coefficients()` | `EqMath.coefficients()` | RBJ cookbook biquads, normalised: b0-b2, a1-a2 |
| `EqMath.responseDb()` | `EqMath.responseDb()` | One biquad gain at hz, in dB |
| `EqMath.peakDb()` | `EqMath.peakDb()` | Highest gain over what can be heard; guard against clipping |
| `EqMath.curve()` | `EqMath.curve()` | dB at points along logarithmic 20 Hz–20 kHz |
| `EqMath.across()` | `EqMath.across()` | Where hz is along curve's width, 0 to 1 |
| `EqTunings` object | `EqTunings` Swift object | Flat, Bass, Warm, Vocal, Bright, Loud, Soft |
| `EqText.parse()` | `EqText.parse()` | AutoEq, Peace, Wavelet, other text formats |
| `MostFilters` (32) | `MostFilters` (32) | Max filters in parsed profile |
| `LongestText` (512 KB) | `LongestText` (512 KB) | Max profile text length |
| `MostPoints` (4096) | `MostPoints` (4096) | Max curve points |

### YouTube Music Client Mapping

| Android `ytmusic` module | iOS Equivalent | Notes |
|---|---|---|
| `YouTubeStreamWalker` | `YTMusicClient` | Fail-soft parser; every guest surface verified live |
| `PlayerIdentities` / `PlayerScripts` | `streamResolution()` | YouTube stream walk with NewPipe failsafe |
| `PoTokens` / `StreamHttp` | `authenticatedStream()` | When signed in; cookie-based auth |
| `PoTokens` failure handling | `failSoft()` | Never throw on parser failure; branch never on display text |
| `Json.kt` parsers | `JSONParsing` | Fail soft: if parser fails, never throw; use `runCatching` pattern |
| `YouTubeMusicClient` | `YTMusicClient` | Main client; guest or signed in |
| `liveCheck` fixtures | `liveVerificationTests()` | 14 fixture tests verified live |
| `streamCheck` / `-Pregion=IN` | `streamDiagnostics()` | Every format's two ends |
| `youtube/SongVersions.kt` | `songVersions()` | Official videos of song; KR$NA: 14 of 15 |
| `resolveAudio` / `officialVersion` | `resolveAudio()` | Same title + version + shared artist; length ranking |
| `bestOfficialAudioForVideo` | `bestOfficialAudioForVideo()` | Same title + version + shared artist; length only ranking |
| `music/get_queue` | `getQueue()` | YouTube Music's "add to queue"; all at once |
| `timed` | ` timedMetadata()` | YouTubeMusic.timed: match by id |
| `SearchClient` | `SearchClient` | Fails soft; never branch on display text |
| `fail-soft parser` | `failSoftParsing` | Core principle: never throw; use `runCatching` |

### Database / Persistence Mapping

| Android Room | iOS Equivalent | Notes |
|---|---|---|
| Room database | `SwiftData` (iOS 15+) | Entity → Model mapping; `@Query` → `@FetchRequest` |
| `MediaStore` scan | `PHAssetCollection` + `URLQuery` | Photos framework for local files |
| `RoomEntity` → Swift `Model` | Direct mapping | Each Room table → Swift struct with `@Persisted` |
| `Dao` methods | `SwiftData` fetch/save | Equivalent operations |
| `playlist-sync.json` | `SwiftData` sync mechanism | Three-way merge ported per-list |
| `SyncPlan` | `SyncPlan` Swift struct | Three-way merge logic |
| `SyncPlanTest` (11 tests) | `SyncPlanTests` | Equivalent unit tests |
| `LocalMusicSource` / `FolderSelection` | `LocalFileSource` | MediaStore → PHAsset + URLs |
| `FolderSelection` | `FolderPicker` | Folder choice UI |
| `KeepService` background | `BackgroundTasks .bgTasksProcessing` | iOS background processing |
| `Keep` flag per song | `isOffline` Swift Bool | SwiftData `@Persisted` |
| `Media3 downloads` | `FileCopies` | Keep as files in `Music/AETHER/` |
| `playlist-sync.json` format | `SwiftData` encoded | Per-list sync file |

### Custom Sources Mapping

| Android `:sources:*` | iOS Equivalent | Notes |
|---|---|---|
| `manifest.json`, `/search`, `/stream/{id}` | `AddonSource` protocol | Same open protocol: manifest, search, stream |
| `:sources:addon` | `CustomAddonSource` | manifest.json, /search, /stream/{id} |
| Exact copy matching | `ExactCopyMatching` | Same title + version markers; edition; lengths within 2.5 s |
| `SourceManager` | `SourceManager` | Choose from kept file, kept store, or stream |
| `ChosenSources` | `ChosenSources` | Lazy preparation: kept file, kept store, stream |
| `sources:local` | `LocalFileSource` | MediaStore → PHAsset + URLs; listener permission |
| `ExactCopy` | `ExactCopy` | 5 s budget; first copy plays; chosen once per play |
| `lateCopies` / `SourceManager.lateCopies` | `lateCopyDetection` | 5 s budget; remembered 30 min; rested 10 min after 2 failures |
| `AddonSource` / `app output/` | `OutputSource` | `/stream` asked first; `streamURL` fallback |
| `checkValidLossless` / `LosslessOutput` | `losslessConnecting` | Only while lossless-capable output connected |
| `BluetoothAudioTracker` | `BluetoothAudioTracker` | Ported: wired, USB, HDMI, dock, Bluetooth (LDAC, LHDC, aptX Lossless, SSC UHQ) |
| `codec status` / `getCodecStatus` | `codecStatus()` | Android 14: app-associated headphones dialog |
| `Error` / `{"error": …}` | `SourceError` | Shown in Settings in addon's own words |
| `5 s budget` / `30 min / 10 min` | `budgetTiming` | Miss: 30 min rest; refused: 10 min; rest after 2 failures |
| `Quality` / `LOSSLESS` | `qualitySettings` | Addon declares default; BitChord answers at own default |
| `bitchordAuth` proof | `addonAuthProof` | AETHER can't make proof; doesn't fake it |

### UI / UX Mapping

| Android UI | iOS Equivalent | Notes |
|---|---|---|
| `Compose` UI | SwiftUI | Declarative UI; equivalent concepts |
| `Modifier.liquidGlass` | `LiquidGlass` SwiftUI view | GlassWeight values port; frost 8 dp, lens 24×24 with colour fringing |
| `Modifier.retained` | `Modifier.retained` / `cached` | Same concept: draw once, reuse |
| `GlassWeight.Control` | `GlassWeight.control` | Tab bar's own glass: never change |
| `GlassWeight.Key` | `GlassWeight.key` | Dragged selector's clear lens |
| `Pane` (deep frost glass) | `Pane` | Same glass with deeper frost |
| `drawLensRim` | `drawLensRim()` | Glass sits on page; draws lens rim |
| `Modifier.anchor` / `Becoming` | `withAnchor()` / `springTransform` | Element registry; transform reads both ends |
| `Modifier.anchor` registry | `anchorRegistry` | Name element while laid out; transform every frame |
| `Glide` (`theme/Fluid.kt`) | `withSpring()` / `animate()` | Apple's response/damping model; momentum projection |
| `DragState` | `DragGesture` / `DragState` | Finger in plain state; no late step cancellation |
| `PredictiveBackHandler` | `interactiveDismissal()` | iOS swipe back: 1:1 from left edge |
| `Pages.kt` rooms rail | `RoomRail` | Screen moves along rail; rooms ride rail |
| `FolderFlight` | `FolderFlight` | Folder page slides in; folder flies to page head opening as it goes |
| `SlotKey` (key + per-copy number) | `SlotKey` | Playlist found by page + name; never by coordinates |
| `PageEntry.order` | `pageOrder` | Rooms drawn in opened order; brought back gets new one |
| `coverBy` (1 - product of slides) | `coverInteraction()` | Continuous when new page comes over going; drifts/dims |
| `PullRipple` (download/cast) | `pullRipple()` | Point gives way toward edge along tanh |
| `Now Playing` growth from mini player | `NowPlayingGrowth` | Island = pill; surface = pill's tint deepening 30% into ground |
| `Growth.squash` (past pill, settle) | `squash()` | Pill takes it smaller and settles |
| `Motion.fluid` (Apple's response/damping) | `withSpring(response:damping:)` | Same model; never timed tween |
| `Glide.follow` (velocity window) | `VelocityWindow` | Hold value under finger/gesture last ~90 ms |
| `framestats` / `gfxinfo` | `FrameTiming` | GPU milliseconds; janky frames |
| `PaintedGlass` (LiquidGlass) | `PaintedGlass` | Frame is about 40 ms; glass samples page by reference |
| `One thing becoming another` (`Anchors`, `Becoming`) | `TransformingElement` | Registry under name; transform reads both ends every frame |
| `ListOrder` / `OrderKey` / `ChoiceMenu` | `ListOrder` / `OrderKey` | Every list offers honourable orders |
| `inOrder` (names by Collator) | `sorted(by: Collator)` | Primary strength; case/accents aside; ties stand |
| `ListOrder.Songs`, `PhoneSongs`, `OwnPlaylist` | `ListOrder.Songs` etc. | Each list offers what it can honour |
| `ListOrder.Songs` reads | `SongsOrder.reads()` | Entry numbers; Library playlists by createdAt/updatedAt |
| `PhoneSongs` reads | `PhoneSong.reads()` | MediaStore `DATE_ADDED` and `DATE_MODIFIED` |
| Folders reads | `Folder.reads()` | Newest song under each |
| `Keymap` per list | `songOrders[listKey]` | `local:12`, `yt:…`, `playlists`, `kept`, `liked`, `phone`, `albums`, `artists` |
| `Menu` (shell's Actions.choices) | `sheetMenu()` | Grows from key's place; under it or over it; glass samples page |
| `DragSheet` (pane glass) | `dragSheet()` | Pane glass sheet |
| `12 figures at rest` (statue morph) | `statueAtRest()` | 12 antique figures; mesh built off main thread; clock advances only while still |
| `LocalPageSettled` (3.5 s stillness) | `pageSettled()` | Nothing over page; rooms rail still; no page sliding; no scrolling; no finger; app resumed |
| `Full screen` (`WindowInsetsController`) | `setFullScreen()` | Hide system bars; `BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE` |
| `Status bars ignoring visibility` | `statusBarsIgnoringVisibility()` | Every page reads bars' room ignoring visibility |
| `Mini player` → `Now Playing` growth | `miniToNowPlaying()` | Pill itself is island; growth from mini player |
| `Dynamic Island` growth | `dynamicIslandGrowth()` | Same concept: island = pill |
| `Now Playing` film fade round dial | `ringFade()` | Same rings, smoothstop with grain instead of gradient of six stops |
| `Stage.cover` (square, 4:5) | `Stage.cover` | Prints stay 4:5; Words on cover capions off |
| Words on cover capitals off | `coverWordsLowercase()` | Settings, Now Playing; on by default |
| Music videos as list on artist pages | `musicVideoList()` | `SectionBlock(playAsList = true)` on artist pages only |
| `Now Playing` light (`MeshGradientBackground`) | `AmbientLight` | Four blobs at (0.20,0.25), (0.80,0.20), (0.75,0.80), (0.25,0.75); orbit speeds 1,-0.7,0.85,-1.15; one turn per 32 s |
| AmbientColors (paletteOf) | `ambientColors()` | Swatches by population; near duplicates dropped; shortfall from art's own hues; lightness 0.28-0.58 |
| Full-screen blur shader | `fullScreenShader()` | BitChord's most expensive; replaced with `Modifier.retained` kept drawing |
| Light movement (1.4 s spring) | `lightSpring()` | 1.4 s response; two lights kept; new song drawn once over last on transparent on 1.4 s spring |
| Last step grained (hash ± half step) | `grainLastStep()` | Fade has no bands; black by dial stays #000 |
| Now Playing opened/closed (100 levels) | `colourChangeLevels()` | About 100 levels crossed with no step over 2.5 levels between frames; 90 fps a second; 1.1% late |
| Ring fade (same smoothstop) | `ringFadeSmoothstop()` | Same rings, smoothstop with grain instead of gradient of six stops; Below Android 13 gradient stays |
| Cover as itself (square, whole) | `coverAsItself()` | Square and whole; prints stay 4:5 |
| Artist music videos as list | `artistMusicVideoList()` | `SectionBlock(playAsList = true)` on artist pages only |
| Song film/video in Now Playing | `songFilmInNowPlaying()` | Tall/square film from iTunes search; no EXT-X-KEY |
| Pull ripple (download/cast) | `pullRipple()` | TanH toward screen edge; picture held at edges |
| Now Playing light measured (30 steps/s) | `lightMovement()` | 30 steps a second (blob shifts ~pixel); video at full rate; GPU 9 ms/frame |
| Light change (100 levels, 1.1% late) | `lightChange()` | About 100 levels crossed with no step over 2.5 levels; 90 fps; 1.1% late; GPU 8-9 ms/frame |
| Ambient (`Ambient.kt`) | `AmbientView` | Ported: four blobs, orbits, speeds, frame count, scrim (10% black top to 38% foot) |
| Cover with no light (stock purple top-up) | `lightCoverTopUp()` | Top up with stock purple if cover gives no light |
| Change of song (two lights, 1.4 s spring) | `songChangeLight()` | Two lights kept; new song drawn once over last, transparent on 1.4 s spring |
| Songs skipped quickly (one change, last) | `quickSkipLight()` | Quick skip: one change to last |
| Cover's own colour read while one plays | `coverColourRead()` | While previous song plays; change starts with previous cover |
| Now Playing film fade round dial (`RingFade`) | `dialRingFade()` | Same rings, smoothstop with grain instead of gradient of six stops; Android 13 stays gradient |
| What moves by itself rests | `movingByItselfRests()` | Dial holds place; fetched waits until opened |
| Ending a cast | `endCastHandoff()` | Remember route before cast; choose again failing that; Bluetooth if speaker was chosen |
| Not changed while measuring (video speed nudges) | `videoSyncNudges()` | By 5 to 15% every few seconds; controller's estimate falls behind then jumps ahead ~230 ms |

### Animation / Motion Mapping

| Android Motion | iOS Equivalent | Notes |
|---|---|---|
| `spring` (PODIUM's Fluid.kt) | `withSpring(response:damping:)` | Apple's WWDC18 model; response and damping named |
| `momentum projection` | `momentumProjection()` | Where a flick lands |
| `rubber band past edges` | `rubberBand()` | Past edge boundaries |
| `withTimedTween` (NOT used) | `animate()` with `spring` | Never timed tween for anything that moves |
| `interruptions keep velocity` | `velocityPersistent()` | Interruptions keep their velocity |
| `Glide.follow` (last ~90 ms) | `velocityWindow(90ms)` | Hold value under finger/gesture |
| `framestats` dump (every half sec) | `frameTimingDump()` | Each dump causes stalls 30-400 ms; idle 3.2% janky polled, 0.14% left alone |
| `janky frames` stepping every other frame | `frameStepping()` | Dropped clock until frames missed deadline |
| `PaintedGlass` (40 ms frame) | `glassFrame()` | About 40 ms; glass samples page by reference; any frame redraws all glass |
| `Cost of glass` (GPU limit 372 MB) | `gpuCostGlass()` | GPU at 372 MB on A059; 280 MB render; 40 MB free |
| `Motion is springs` (CLAUDE.md) | `springBasedMotion()` | Apple's response and damping; never timed tween |
| `One glass: the tab bar's` | `singleGlassTabBar()` | Never change tab bar's own glass; everything else from it |
| `Glass that sits on a page` has nothing to sample | `glassSamplesNothing()` | Draws lens rim (`drawLensRim`) |
| `Label is plain spaced capitals` (`Strapline`) | `plainLabel()` | Never a capsule |
| `Type by role, as on Listen` | `roleBasedTypography()` | Pinyon Script for names/pages wordmark; EB Garamond for headings; Montserrat for names |
| `Pinyon Script` | `PinyonScript` font | Available on iOS |
| `EB Garamond` | `EBGaramond` font | Available on iOS |
| `Montserrat capitals` | `MontserratCapital` | For names of things |
| `JetBrains Mono` | `JetBrainsMono` | Where characters are pictures; Line lyrics are drawing |
| `Motion is springs` (CLAUDE.md) | `physicsBasedMotion()` | Response and damping; never timed tween |
| `Design first` | `designFirstEvaluation()` | Judge every change by how it looks and feels on phone |
| `Nothing fake` | `noFakeFeatures()` | No hardcoded content; no buttons without action |
| `Design company` | `designCompanyStandards()` | Judge by how looks and feels; check on phone before done |

### Animation Specific Effects

| Android Effect | iOS Equivalent | Notes |
|---|---|---|
| `Halftone statue` (12 figures, 9 s cycle) | `halftoneStatue()` | 12 antique figures; dots ranked brightness 24 equal shares; Hilbert curve pairing; 9 s: each dot lifts, crosses, lands; face arrives last; off-screen layer while moving; 40 ms frame |
| `Particle-based dot morphing` | `dotMorphing()` | Every 9 s: dots lift, cross, land as next god; face arrives last |
| `Liquid glass` (frost 8 dp, lens 24×24) | `liquidGlass()` | Frost: 8 dp; lens: 24×24 with colour fringing; third of resolution; Stretch never > 6 dp past rest |
| `One glass: tab bar` | `singleTabGlass()` | Never change tab bar's own glass |
| `Bloom` on held word | `wordBloom()` | Held note glowing; 6 dp blurred copy at 0.62 cut to letters |
| `Swelling letter by letter` | `letterSwelling()` | Word held long enough (1.1 s alone, 0.9 s + 200 ms letter) swells letter at a time, never in Han/kana/Hangul/joined scripts |
| `Every other line alpha` | `lineAlphaSequence()` | Alpha: 1, 0.74, 0.6, 0.48, 0.4, 0.34 and blur: 0, 1, 1, 1.7, 2.4 dp; page at 0.98; line being sung at 1 |
| `Line leads singing by silence` | `lineLeadsSinging()` | 350 to 500 ms before next line; critically damped spring as long as that lead |
| `BitChord's 400 ms curve` | `bitChordCurve()` | Handover still travelling when next comes; added to, not restarted |
| `Verse rows alpha/blur` | `verseRowAppearance()` | Alpha: 1, 0.74, 0.6, 0.48, 0.4, 0.34 and blur: 0, 1, 1, 1.7, 2.4 dp; page at 0.98; line being sung at 1 |
| `Verse leads singing by silence` | `verseLeadsSinging()` | 350 to 500 ms before next line; critically damped spring |
| `Haptic tick at queue swap` | `hapticTick()` | At each queue swap; spring into place when let go; long press on song/hadle |
| `Spring into place` | `springIntoPlace()` | After long press let go |
| `Long press on song/hadle` | `longPressOnSong()` | Long press gesture recognition |
| `Now Playing light` (MeshGradientBackground) | `nowPlayingLight()` | Four blobs at (0.20,0.25), (0.80,0.20), (0.75,0.80), (0.25,0.75); orbit speeds 1,-0.7,0.85,-1.15; one turn per 32 s; BitChord's paletteOf; scrim 10% black top to 38% foot |
| `Ambient colors` (paletteOf) | `ambientColors()` | Swatches by population; near duplicates dropped; shortfall from art's own hues; lightness 0.28-0.58 |
| `Full-screen blur replaced by kept drawing` | `keptShaderDrawing()` | First version: shader on every frame at 90 fps; video at 18 fps; after: light drawing only when light moves; 30 steps a second; blob shifts ~pixel; video at full rate (29.3-29.8 gpu 9 ms/frame) |
| `Light moves 1.4 s spring` | `light1_4sSpring()` | Two lights kept; new song drawn once over last, transparent on 1.4 s spring |
| `Last step grained (hash ± half step)` | `lastStepGrained()` | Fade has no bands; black by dial stays #000 |
| `About 100 levels, 1.1% late` | `colourChange100Levels()` | About 100 levels crossed with no step over 2.5 levels between frames; 90 fps a second; 1.1% late; GPU 8-9 ms/frame |
| `Ring fade (smoothstop, grain)` | `ringFadeSmoothstop()` | Same rings, smoothstop with grain instead of gradient of six stops; Below Android 13 gradient stays |
| `Cover as itself (square, whole)` | `coverSquareWhole()` | Prints stay 4:5; Words on cover capitals off; Settings, Now Playing; on by default |
| `Artist music videos as list` | `artistVideoList()` | `SectionBlock(playAsList = true)` on artist pages only |
| `Song film/video in Now Playing` | `songFilmInNowPlaying()` | Tall/square film from iTunes search; no EXT-X-KEY; checked live: 2 of 6 tried |
| `Pull ripple (tanH toward edge)` | `pullRipple()` | Point gives way toward screen edge only as far as room allows; along tanh; picture stays held at edges |
| `Now Playing film fade round dial (`RingFade`)` | `dialRingFade()` | Same rings; smoothstop with grain instead of gradient of six stops; Below Android 13: gradient stays |
| `What moves by itself rests` | `movingByItselfRests()` | Dial holds place; fetched waits until opened |
| `Ending a cast` (remember route) | `endCast()` | Remember route before cast; choose again failing that; Bluetooth if speaker was chosen |
| `Video sync nudges (5-15%, every few s)` | `videoSyncNudges()` | Controller's estimate falls behind then jumps ahead ~230 ms every few seconds; with light or without; picture doesn't stall |
| `Figures at rest (12, 3.5 s stillness)` | `figuresAtRest()` | 12 antique figures; mesh built off main thread; clock advances only while still: touch mid-change holds with no frames; 3.5 s of stillness (nothing over page; rooms rail still; no page sliding; no scrolling; no finger; app resumed) |
| `Full screen (WindowInsetsController)` | `fullScreenController()` | Hide system bars; `BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE`; every page reads bars' room ignoring visibility |
| `Status bars ignoring visibility` | `statusBarsIgnoringVisibility()` | Every page reads bars' room ignoring visibility |
| `Now Playing grows from mini player` | `nowPlayingGrowthFromMini()` | Pill itself is island; rounded rectangle from pill's bounds; to screen's; its corners from pill's to screen's own; surface = pill's tint (Control glass 40%) deepening into ground by 30% of the way, with glass's lit rim along its edge until screen; real pill hidden while it's up; what's written on pill rides its top edge and goes by 12%; print itself flies from pill's cover to its place, drawn from its own kept drawing over everything it passes (in a texture of its own while it flies, so its shader and words aren't made again at every size); pill's own cover over it for first 8%; Now Playing's parts fade up from 94% to 80% inside island, always inside; Springs with Apple's bounce (opening 0.5 s at 0.78, closing 0.46 s at 0.72); past the pill on way back, pill takes it a little smaller and settles (`Growth.squash`); song's film or video takes over from print over last fifth of way in; Now Playing stays made and in picture once there's a song, cut to nothing while it's down (empty clip); closed: what moves by itself in it rests, dial holds its place, fetched waits until it's opened |
| `Dynamic Island growth` | `dynamicIslandGrowth()` | Same concept as Now Playing growth from mini player |
| `Now Playing's inner ring brighter during mix` | `dialInnerRingMix()` | During Automix: cover goes up as dots of incoming song's colour and comes down as next one's; following blend's progress frame by frame (incoming player's clock) |
| `ClockDial MixArc` | `clockDialMixArc()` | Dial's mark of mix glides to new plan; comes up where it appears; fades where it goes |
| `Automix badge at foot of dial` | `automixBadge()` | "Automixing" at the foot during mix |
| `Now Playing parts fade up from 94% to 80%` | `nowPlayingFadeUp()` | Fade up from 94% to 80% inside island, always inside |
| `Song change: two lights, 1.4 s spring` | `songChangeLights()` | Two lights kept; new song drawn once over last one, transparent on 1.4 s spring; songs skipped quickly make one change, to the last; cover's own colour read while one before it plays, so change starts with its cover |
| `Now Playing parts fade up from 94% to 80% inside island` | `nowPlayingFadeUpInside()` | Always inside island |
| `Song change: two lights, new song over last, 1.4 s spring` | `songChangeTwoLights()` | New song drawn once over last, transparent on 1.4 s spring; songs skipped quickly make one change, to the last; cover's own colour read while previous plays; change starts with previous cover |
| `Now Playing fade up from 94% to 80% inside island, always inside` | `nowPlayingFadeUpInsideAlways()` | |
| `Song change two lights, 1.4 s spring, cover colour read while previous plays` | `songChangeWithCoverRead()` | |

### Typography Mapping

| Android Typeface | iOS Equivalent | Notes |
|---|---|---|
| `Pinyon Script` (names, wordmark) | `PinyonScript` | All in capitals; name all in capitals goes in serif's capitals |
| `EB Garamond` (section headings, reading) | `EBGaramond` | For reading; section headings |
| `Montserrat capitals` (names of things) | `MontserratCapital` | For tracks, settings, menu entries; a name all in capitals goes in the serif's capitals |
| `JetBrains Mono` (where chars are pictures) | `JetBrainsMono` | Only where characters are pictures; Line lyrics are a drawing, not a face |
| `Artist's own lettering` | `artistLettering()` | Where Apple Music has it, stands in for their name, in white |
| `Type.name` (capitals in serif) | `nameInSerif()` | All in capitals goes in serif's capitals |
| `Reading` | `readingTypeface()` | EB Garamond |
| `Section headings` | `sectionHeadings()` | EB Garamond |
| `Names of things (tracks, settings, menu entries)` | `namesOfThings()` | Montserrat capitals |
| `No other faces` | `noOtherFaces()` | JetBrains Mono only where characters are pictures |
| `Design first` | `designFirstTypography()` | Judge every change by how it looks and feels |

### Permission Mapping

| Android Permission | iOS Equivalent | Notes |
|---|---|---|
| `READ_EXTERNAL_STORAGE` | `NSPhotoLibraryAdditionDescription` | Photos framework additoin description |
| `WRITE_EXTERNAL_STORAGE` | `UIDocumentPicker` | File import picker |
| `FOREGROUND_SERVICE` | `Background Modes` (Audio, Background Fetch) | App capabilities in Xcode |
| `ACCESS_FINE_LOCATION` | Not needed | Music player doesn't need location |
| `INTERNET` | `NSAppTransportSecurity` | ATS configuration |
| `BLUETOOTH` | `Bluetooth Central/Peripheral` | Bluetooth capabilities |
| `VIBRATE` | `AudioHaptics` | Haptic feedback on iOS |
| `FOREGROUND_SERVICE` | `Background Audio` | AVAudioEngine with background mode |

### Feature Parity Gaps (Android → iOS)

| Feature | Android Implementation | iOS Equivalent | Gap Notes |
|---|---|---|---|
| **Bit-perfect USB DAC** | `ExclusiveUsbOutput`, `MixerTransport` (Android 14) | Limited on iOS; iOS 14+ has some USB Audio Class support but not equivalent | Documented limitation; verify format where available |
| **ONNX Runtime Automix models** | Native C++ models + ONNX Runtime (ARM only) | Not available on iOS; DSP fallback for tempo/beat/energy/phrases/key analysis | Core feature ported with Swift DSP; ONNX models not runnable |
| **Google Cast** | `CastController`, `CastDialog` (GPL-3.0) | No direct equivalent; would require Google Cast SDK (iOS not supported) | Omitted with documentation; phone stays source |
| **372 MB GPU limit** (Halftone statue) | Android A059 measurement | iOS varies by device; reduced vertex count for Metal shader | Performance profile different; test on device |
| **Android 14 `getCodecStatus`** | `getCodecStatus()` with companion dialog | Android 14 app-associated headphones dialog | iOS: limited codec info via `AVAudioSession`; document limitations |
| **Samsung FLAC decoder bug** | Avoided via `flacSafeCodecs` | Different decoder behavior on Samsung | iOS decoder quality varies; test on device |
| **Widget GPU memory (372 MB)** | Android GPU memory class | iOS: varies by device model | Different profiling; test on target devices |
| **Custom addon `bitchordAuth` proof** | BitChord's app-proved key | AETHER can't make proof; doesn't fake | Omitted; open protocol without auth requirement |
| **Tidal addon DRM** | `HybridCenc`, `HybridMediaServer` with content key | Bypasses DRM; not ported | Explicitly not ported per §5 (no DRM circumvention) |
| **Spotify sign-in** | `SpotifyAuthRepository`, web player cookie (`sp_dc`) | Private API with signed tokens | Not ported; only public playlist page reads |
| **Voice model open-unmix** | ONNX Runtime UMX-HQ vocals (MIT) | ARM-only; x86 models don't run | DSP fallback for voice detection in automix |
| **BitChord's loop mix (two songs looped)** | Precise audio sink needed | Needs own sink; not built; falls back to blends | Automix falls back to crossfade without loop mix |
| **Tempo map with 1.5x buffer** | `setEnableAudioOutputPlaybackParameters`, buffer 1.5x not 8x | Media3 Sonic approach | iOS: use `AudioUnitParameter` tempo; similar approach |
| `replayGain` (Gramophone port) | Settings ▸ Sound: off/by song/by album | Gramophone native compressor not ported | Gain held to song's own peak; two guards: unreadable tags → leave alone, no tag → ≤15 dB raise |
| `Verse line timing (scripts)` | Urdu/Hindi/Korean/Chinese shaped from system font | Not taken: PaxSenix, Musixmatch (token borrowing) | Script support limited to listed libraries |
| `Romanisation (kj Chinese/Japanese)` | ICU `Any-Latin`, Hepburn, pinyin | Japanese with kanji: needs dictionary (not taken) | Romanisation available for supported scripts |
| `Full-text local search` | Room `full-text search` | SwiftData/NSPredicate-based search | Equivalent functionality; different implementation |
| `MediaStore columns` | `PHAsset` metadata | Different metadata schema | Map equivalent fields; some Android-specific columns unmappable |
| `Download cache keyed by song+quality` | `ChunkedDataSource` per-client ranges | `URLSession` range requests | Equivalent; different source architecture |
| `SyncPlan three-way merge` | `playlist-sync.json` per list | SwiftData sync mechanism | Three-way merge logic ported; file format different |
| `Room full-text search` | SwiftData/NSPredicate search | Different search engine | Equivalent capability; different implementation |
| `DSP Chain ReplayGain` | `ReplayGainUtil` (every way levels written) | Gramophone native compressor not ported | Two guards implemented; different encoder |
| `Samsung FLAC decoder` | `c2.android.flac.decoder` asked for float | Avoided via `flacSafeCodecs` | iOS decoder quality varies; different code path |
| `AudioFloatOutput not enabled` | `setEnableAudioFloatOutput` not called | FLAC played as 16-bit on speaker | iOS: float where available; 16-bit on speaker |
| `BitChord's 372 MB GPU` | GPU class GC372 | iOS varies by device | Different hardware profile; test on device |
| `Custom sources `bitchordAuth`` | BitChord's app-proved key | AETHER can't make proof; open protocol without | Omitted; documented limitation |
| `LastWave's Tidal addons (hybrid-v1)` | `HybridCenc`, `HybridMediaServer` with content key | Bypasses DRM; explicitly not ported | Per §5: no DRM circumvention or protected-content decryption |
| `Spotify sign-in with PKCE` | `sp_dc` cookie + time-based tokens | Not ported; only public page reads | Per terms; limited functionality |
| `NewPipeExtractor (GPL-3.0)` | Fail-soft YouTube parsing | Different YouTube client | Equivalent fail-soft principle; different implementation |
| `BitChord's direct USB/Audio drivers` | Native drivers | Not available on iOS | Documented; iOS has own Audio/MIDI drivers |
| `Android exclusive MMAP AAudio` | `AudioQueue` / `AudioBufferList` | Different audio API | iOS: `AVAudioEngine`; shared mixing by nature |
| `Android `AudioOutputPolicy`` | Route probed each setup | iOS: `AVAudioSession` route property | Equivalent concept; different API |
| `BitChord's Bluetooth codec telemetry` | LDAC/LHDC/aptX Lossless/SSC UHQ readout | Not ported | Documented limitation; iOS Bluetooth info limited |
| `Android `setPreferredMixerAttributes`` | `AVAudioSession.CategoryOptions` | Different session config | Equivalent music mixing goals; different API |
| `Android `setAudioSessionId`` | `AVAudioSession` shared instance | Same concept; different implementation | Map to `AVAudioSession.sharedInstance()` configuration |
| `Android `DirectTrackStream`` | `AVAudioEngine` node source | Different architecture | Equivalent playback source; different node tree |
| `Android `SignalPath` / `QualityBadge` | Measured format reporting | Same principle; different structs | Report measured; never guess—iOS principle same |
| `Android `setEnableAudioFloatOutput`` | `AVAudioFormat pcmFloat32` | Different float enable flag | iOS: enable float format where supported; 16-bit speaker fallback |
| `Android `setAudioSessionId`` | `AVAudioSession` category `.playback` | Same music app session | Configure shared session; same goals |
| `Android `ExoPlayer` vs `MediaPlayer`` | `AVFoundation` / `AVAudioEngine` | Different player architecture | AVFoundation is iOS equivalent; AVAudioEngine for DSP |
| `Android `NativeProcessingAudioSink`` | `AVAudioEngine` with DSP chain | LastWave's C++ engine | Port DSP chain line for line; Swift port of C++17 DSP |
| `Android `PrecisionAudioSink`` | `PrecisionAudioSink` Swift port | Every format → float blocks → DSP → 16-bit or float output | Same concept; Swift implementation |
| `Android `AudioTrack` (float)` | `AVAudioPlayer` / `AVAudioEngine` float format | Different audio track architecture | iOS: `AVAudioEngine` with float format nodes |
| `Android `DirectTrackStream`` | `AVAudioEngine` input node | Different stream direction | iOS: `AVAudioEngine` can have input/output nodes |
| `Android `InternalDirectStream`` | `AVAudioEngine` mix | Different internal stream | iOS: `AVAudioEngine` mixing architecture |
| `Android `QualityBadge`` | Measured format report struct | Same principle; different type | Report measured format; never guess—same tenet |
| `Android `setEnableAudioOutputPlaybackParameters`` | `AudioUnitParameter` tempo | Media3 Sonic equivalent | iOS: `AudioUnitParameter` tempo with flush |
| `Android `SpeedSizedBuffer (1.5x)` | Custom buffer sizing | Not Media3's 8x | iOS: similar buffer control; flush processors on change |
| `Android `LoopMixPort.supportsLoopMix`` | Loop mix fall back to blends | Not built; needs precise sink | Automix falls back to crossfade without loop mix |
| `Android `OnBitChordAutomixController`` | `AutomaxEngine` two-player | Same two-player concept | Standby player + main player with session/audio focus/headphones |
| `Android `TransitionFilterProcessor (24 dB/octave)` | `TransitionFilterProcessor` Swift | Same filter design | 24 dB/octave sweeps; bass swap; echo out; headroom trim |
| `Android `CrossfadeSchedule (2-12 s)` | `CrossfadeScheduler` | Same length range | Equal-power curves (cos, sin); 4 s lead-in |
| `Android `AutomixController` | `AutomixEngine` | Same two-player controller | Incoming at cue; handoff mid-blend; phase lock; fader ride |
| `Android `AutomixAudio (256 MB cache)` | `AutomixAudio` with LRU cache | Same cache concept | 256 MB cache for next song fetch |
| `Android `Crossfader (equal-power cos/sin)` | `Crossfader` equal-power curves | Same curves | Never between album tracks running into each other |
| `Android `SleepTimer (presets + "after this song")` | `BackgroundTasks` deadline | Same concept | iOS BackgroundTasks framework |
| `Android `ChunkedDataSource (range sizes)` | `URLSession` range requests | Different source | Per-client range sizes (`rangeBytesFor`); sequential like BitChord |
| `Android `MediaStore scan`` | `PHAssetCollection` + `URLQuery` | Different library access | Photos framework equivalent; different API |
| `Android `Room database`` | `SwiftData` (iOS 15+) | Different persistence | Entity-Model mapping; `@Persisted` vs `@Entity` |
| `Android `playlist-sync.json`` | Per-list `playlist-sync.json` | SwiftData sync mechanism | Three-way merge logic; file format adaptation |
| `Android `Room full-text search`` | SwiftData/NSPredicate search | Different search engine | Equivalent capability; different implementation |
| `Android `Etc` | Various | Map case by case | Feature-by-feature mapping required |

## Summary of Mapping Principles

1. **Never invent API**: Use actual Apple frameworks (AVFoundation, AVAudioEngine, SwiftData, WidgetKit, ActivityKit)
2. **Preserve philosophy**: Same quality-honesty principles; "measured, never claimed"
3. **Fail soft**: Same principle: never throw on parser failure; use `runCatching`/`runCatching`
4. **No secrets in code**: Same: sessions sealed at rest; no hardcoded keys
5. **Open media only**: Same: custom sources play unencrypted streams listener adds
6. **Quality first**: Same: measured format wins; never guess sample rate/bit depth
7. **Black and white + music's colour**: Same: #000 background, white type, greys; cover colour as accent
8. **Type by role**: Same: Pinyon Script / EB Garamond / Montserrat
9. **Motion is springs**: Same: `withSpring`; never timed tween
10. **One glass**: Same: tab bar's glass never changed; everything from it