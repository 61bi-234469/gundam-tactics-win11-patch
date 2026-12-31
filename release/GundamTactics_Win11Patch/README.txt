ガンダムタクティクス MOBILITY FLEET0079
Windows 11 互換パッチ v1.5.0
========================================

このパッチは、Windows 11 でガンダムタクティクスを遊べるようにするためのものです。
お手持ちのゲームをインストールしたフォルダに当てて使います。ゲーム本体のファイル
(gundam.exe やムービー)は含まれていません。

対象: 01版 『ガンダムタクティクス MOBILITY FLEET0079 復刻版』
            (2001年9月19日発売、Windows 95/98/Me 用)
      96版 『ガンダムタクティクス MOBILITY FLEET0079』
            (1996年発売のオリジナル版、Windows 95 用)
      → 96版の手順は「■ 96版(1996年のオリジナル版)の場合」を見てください。


■ 直ること
Windows 11 で動かすと、プロパティの設定(互換モード、管理者として実行など)や
パソコンの環境によって、次の問題が起きることがあります。このパッチを当てると、
これらを解決できます(プロパティの設定や、画面の色数の変更は不要です)。
- 起動時に「16ビットモードで実行してください」のエラーが出る
- BGM・効果音が鳴らない
- ムービーが真っ暗になる、または飛ばされる
- フェードなどで画面が上下反転する
- 画面内にユニットなどがいないときに、バトルカウントが早送りされない
- 特定のハーバー画面で不自然な縦線が表示される
- 画面が暗転するときに前の画面がうっすら残る、フェードが一瞬で終わって見えない
- BGM が最初に戻ってループするときに、曲の頭が少し欠ける
また、ゲーム画面を大きなウィンドウや全画面で遊べるようになります。
v1.4.0 からは、メニューバー、ウィンドウの位置と大きさの記憶、ゲームの同時起動
(設定ファイルで許可したとき)にも対応しています。
v1.5.0 からは、表示スケールが 100% より大きい画面でもぼやけず、遊んでいる間の
CPU の使用も大きく減ります。


■ 用意するもの
- Windows 11
- インストール済みのガンダムタクティクス(CD からインストールしたもの)
  96版の場合はゲームの CD(または CD の ISO イメージ)


■ パッチの当て方
1. ゲームを終了しておきます。
2. ダウンロードした ZIP ファイルを右クリックして「プロパティ」を開き、
   下のほうに「許可する」のチェックがあればチェックして「OK」を押します。
   (これをしないと、手順 4 で警告が出ることがあります)
3. ZIP を右クリックして「すべて展開」を選び、好きな場所に展開します。
   (ゲームのフォルダの中に展開してもかまいません)
4. 展開したフォルダの中の「install.bat」をダブルクリックします。
   - セキュリティの警告や「Windows によって PC が保護されました」が出たら、
     「実行」(または「詳細情報」→「実行」)を押してください。
5. ゲームのフォルダが自動で見つからないときは、フォルダを選ぶ画面が出ます。
   gundam.exe が入っているフォルダを選んでください(01版の既定は
   C:\Program Files\BANDAI\GundamTactics。C:\G-TACT はセーブデータの保存先です)。
   ゲームのフォルダを install.bat の上にドラッグ&ドロップしても指定できます。
6. 「よろしいですか? (Y/N)」と出たら Y を入力して Enter を押します。
   続けて「互換性の設定を外しますか? (Y/N)」と出たときも Y を入力して Enter を
   押します(パッチ前に設定した互換モードのままだと BGM が鳴りません。
   外した設定は、パッチを外すと元に戻ります)。
7. 「完了しました」と表示されたら終わりです。何かキーを押して画面を閉じます。
8. ゲームのフォルダの gundam.exe をダブルクリックして遊んでください。

※ ゲームを C:\Program Files などに入れている場合は、途中で「このアプリが
  デバイスに変更を加えることを許可しますか?」と出ます。「はい」を選んでください。
※ 以前のバージョン(v1.0.x から v1.4.2 まで)のパッチを当てている場合も、
  そのまま同じ手順で上書きできます。先に元に戻す必要はありません。


■ 96版(1996年のオリジナル版)の場合(v1.2.0 から)
96版はゲームをパソコンにコピーせず CD から起動する方式なので、このパッチが
CD の中身をフォルダへコピーしてから当てます。QuickTime も CD の qt32.exe から
取り出してゲームのフォルダに置くので、QuickTime をインストールする必要はありません
(Windows には何もインストールしません)。
1. ゲームの CD をドライブに入れます(CD の自動再生の画面は閉じてかまいません)。
   CD の ISO イメージを持っている場合は、ダブルクリックしてマウントしても使えます。
2. 上の「■ パッチの当て方」の 1〜4 と同じように install.bat を実行します。
3. 「96版のディスクが見つかりました」と表示され、ゲームをコピーする場所を選ぶ
   画面が出ます。好きな場所を選ぶと、その中に「GundamTactics96」フォルダを作って
   コピーします(何も選ばずに閉じると C:\GundamTactics96 になります)。
   - CD が見つからないときはフォルダを選ぶ画面が出るので、CD のドライブを選びます。
   - セーブデータは今までどおり C:\G-TACT に保存されます(コピー先には入りません)。
     C:\G-TACT はコピー先に選ばないでください。
4. 「コピー先のフォルダ: ...」と表示されたら Y を入力して Enter を押します。
   コピーには数分かかることがあります。
5. 「完了しました」と表示されたら、コピー先のフォルダ(既定は C:\GundamTactics96)の
   gundam.exe を起動してください。起動に CD は不要です。96版をインストールしたときにできたスタートメニューの
   ショートカットは CD の gundam.exe を指しているので使わないでください。
※ 96版の setup.exe や qt32.exe(QuickTime のインストール)は実行しなくてかまいません。
※ 01版もインストールしてある場合は「1 = このフォルダにパッチを当てる /
  2 = 96版のディスクからコピー」と聞かれるので 2 を選びます。CD のドライブを
  install.bat の上にドラッグ&ドロップしても 96版を指定できます。


■ パッチを外す(元に戻す)
1. ゲームを終了しておきます。
2. 「uninstall.bat」をダブルクリックし、同じように Y を入力します。
   (01版と96版の両方にパッチを当てている場合は、外したいほうのゲームの
    フォルダを uninstall.bat の上にドラッグ&ドロップしてください)
   ゲームはパッチを当てる前の状態に戻ります。
   (96版の場合、CD からコピーしたゲームのフォルダはそのまま残ります。
    不要ならフォルダごと削除してかまいません。セーブデータは C:\G-TACT にあるので
    消えません)


■ 画面の大きさ(v1.1.0 から)
- ゲームのウィンドウは、画面に収まる大きさ(元の 576×416 の 2 倍など)で開きます。
- ウィンドウの端をドラッグして好きな大きさにしたり、最大化したりできます。
  縦横の比率はそのままで、余った部分は黒く表示されます。
- Windows の「拡大/縮小」が 100% より大きい画面(125%、150% など)でも、
  ぼやけずに表示します(v1.5.0 から)。倍率は画面の実際のドット数で数えるので、
  scale=2 などを自分で書いている場合は、以前より小さく見えることがあります。
  そのときは数字を大きくしてください。
- Alt キーを押しながら Enter キーを押すと全画面表示になります。
  もう一度押すと元のウィンドウに戻ります。
- ムービーや読み込みの最中でも、タイトルバーをドラッグしてウィンドウを
  動かせます(v1.4.0 から。ムービーは動かしている間も再生が続きます)。
- 大きさなどの設定は、メニューバー(下の「■ メニューバー」)からも変えられます。
  メモ帳で変えたいときは、ゲームのフォルダに「qtim_compat.ini」という
  名前のファイルを作り、[display] の行に続けて設定を書きます。例:

    [display]
    scale=off

  書ける設定:
  - scale=off      パッチを当てる前と同じ、元の大きさ(576×416)のウィンドウに戻す
  - scale=2        起動したときの大きさを 2 倍にする(1、3、4 なども指定できます。
                   1 は元の大きさですが、off と違ってメニューバーなどが使えます。
                   画面に入らない大きさのときは、入るいちばん大きい倍率になります)
  - high_dpi=0     Windows の表示スケールが 100% より大きい画面で、以前の版と同じ
                   表示(Windows による拡大。少しぼやけます)に戻す
  - filter=nearest 拡大した絵をぼかさず、ドットのくっきりした表示にする
  - filter=smooth  拡大した絵をいつもなめらかに表示する
  - fullscreen=1   起動したときから全画面表示にする
  - fade_ms=0      画面のフェードを元の速さ(一瞬)に戻す
                   (既定は 50。ミリ秒で、最大 2000 まで指定できます)
  - idle_rest=0    ゲームが待っている間に CPU を休ませる機能を切る
  - menu=0         メニューバーを隠す
  - remember_window=0  ウィンドウの位置と大きさを記憶しない
                   (記憶していると、起動したときの大きさは scale より記憶した方が
                   使われます。メニューの「位置と大きさを最初の状態に戻す」で
                   記憶を消せます)
  [audio] の行に続けて書く設定:
  - song_gap_ms=1250  BGM が別の曲に替わるとき(戦闘の START / STOP など)の、
                   曲と曲の間の無音の長さ(ミリ秒、0〜5000)
  - song_tail_ms=700  そのとき、押してから前の曲が止まるまでの長さ
                   (ミリ秒、0〜5000。どちらも書かなければこの値です)
  [game] の行に続けて書く設定:
  - multi_instance=1  ゲームの同時起動を許可する(既定は 0。メニューにはありません)


■ メニューバー(v1.4.0 から)
- ゲームのウィンドウの上にメニューバーが付きます。
  - ゲーム: ゲームを終了(ゲームの終了確認がそのまま出ます)
  - 表示: ウィンドウの大きさ(1〜4 倍)、全画面表示、拡大の補間(自動/くっきり/
          なめらか)、メニューバーを隠す、ウィンドウの位置と大きさを記憶する、
          位置と大きさを最初の状態に戻す
  - ツール: スクリーンショットを保存、スクリーンショット・セーブデータ・
          ゲームのフォルダを開く、設定ファイル(qtim_compat.ini)を開く
  - ヘルプ: バージョン情報(パッチのバージョンと、攻略データ・配布ページ・
          ソースコードへのリンクを別のウィンドウに表示。ゲームは止まりません)
- メニューはマウスで使います。Alt キーだけを押しても、メニューには移りません
  (方向キーはゲームの操作のまま使えます)。
- メニューを開いている間はゲームが止まります。戦闘のムービーは止まった所から
  続きます(BGM は鳴り続けます)。
- メニューで選んだ設定は qtim_compat.ini に保存され、次に起動したときも使われます
  (全画面表示は保存されません。起動したときから全画面にしたいときは、下の
  fullscreen=1 を設定ファイルに書いてください)。
- メニューバーを隠したときは、タイトルバーを右クリックして出るメニューの
  「メニューバーを表示」で戻せます。
- ウィンドウの位置と大きさ(最大化しているかどうかも)を覚えていて、次に起動した
  ときは同じ場所・同じ大きさで開きます。モニターの構成が変わって画面の外に
  なるときは、画面の中に移します。
- スクリーンショットは、ピクチャフォルダの「GundamTactics」に、拡大前の
  元の大きさ(576×416)の PNG で保存されます。ピクチャフォルダを OneDrive に
  入れている場合は、OneDrive にも同期されます。
- ゲームを C:\Program Files の中に入れている場合、設定は Windows の仕組みで
  ユーザーごとの別の場所(VirtualStore)に保存されます。そのため、エクスプローラー
  で見える qtim_compat.ini とは別のファイルになることがあります。設定ファイルを
  開くときは、メニューの「設定ファイル (qtim_compat.ini) を開く」を使ってください。
- 元の大きさの画面(scale=off)では、メニューバーは付きません。


■ ゲームを 2 つ以上同時に起動するとき(v1.4.0 から)
- 元のゲームと同じく、最初はゲームを 1 つしか起動できません(2 つ目は「ERROR」と
  表示されて終わります)。
- 同時に起動したいときは、ゲームのフォルダの qtim_compat.ini に次の 2 行を書きます
  (メニューからは変えられません。メニューの「ツール」→「設定ファイル
  (qtim_compat.ini) を開く」で開けます)。元に戻すときは 1 を 0 にするか、
  2 行を消します。

    [game]
    multi_instance=1

  - 設定は、次に起動するゲームから使われます。
  - 設定はゲームのフォルダごとです。01版と 96版を同時に起動するときは、後から
    起動する方のゲームのフォルダに書いてください。
- ただし、セーブデータはすべてのゲームで共通です(01版と 96版でも共通です)。
  - 同じセーブ番号に別々のゲームからセーブすると、後からセーブした方で
    上書きされます。
  - 別のゲームでセーブした内容は、ゲームを起動し直すまで「ロード」に
    表示されません。
  セーブするゲームは 1 つに決めるか、ゲームごとに別々のセーブ番号を使ってください。
- 2 つ目以降のゲームも、最後に動かしたゲームと同じ位置に開きます。
  重なって見えるときは、タイトルバーをドラッグしてずらしてください。


■ ゲームのフォルダについての注意
- ゲームはどのフォルダに置いてもかまいません(ドキュメントやデスクトップ、
  日本語の名前のフォルダでも動きます)。
- ただし、次のようなフォルダでは動かないため、パッチの適用が止まります。
  - とても長いパスのフォルダ(目安: フォルダのパスが半角 230 文字、
    全角 115 文字を超えるもの)
  - 韓国語や絵文字など、日本語の Windows で使えない文字を含む名前のフォルダ
  その場合は C:\GundamTactics のような短いフォルダへゲームのフォルダごと移してから、
  もう一度 install.bat を実行してください。
- パッチを当てた後にゲームのフォルダを移動するときは、フォルダの中身を
  まるごと移してください(パッチが作った gundam.exe.orig・QTIM32R.DLL・
  CMGR32R.DLL も必要です)。
- パッチを当てたゲームは、BGM をループさせるためにゲームのフォルダの中へ
  「MidiLoop」フォルダを作ります(元の曲ファイルは変更しません)。
  パッチを外すと自動で削除されます。
- ゲームはショートカットからではなく、gundam.exe を直接ダブルクリックして
  起動するのが確実です。ショートカットを使う場合は「作業フォルダー」を
  ゲームのフォルダにしてください。


■ うまくいかないとき
- 「ゲームが起動しています」
    ゲームを終了してから、もう一度実行してください。
- 「QTIM32.DLL / CMGR32.DLL が元のファイルではありません」
    以前、パッチのファイルをゲームのフォルダへ直接コピーして上書きした
    可能性があります。ゲームを再インストールしてから、もう一度実行してください。
- 「gundam.exe が想定しているファイルと違います」
    別のバージョンのゲームや、別のパッチを当てた gundam.exe の可能性が
    あります。ゲームを再インストールしてから、もう一度実行してください。
- BGM が鳴らない、起動のたびに管理者の確認が出る
    パッチを当てる前に設定した互換モードが残っています。gundam.exe を右クリック →
    「プロパティ」→「互換性」タブでチェックをすべて外して「OK」を押してください
    (「全ユーザーの設定を変更」の中にもチェックがあれば外します)。
- 途中で失敗しても、ゲームのファイルは実行前の状態に自動で戻ります。
- 解決しないときは、画面に表示された「詳細」のメッセージを添えてお知らせください。


■ 注意事項
ファンによる非公式の互換パッチです。原作の権利者・販売元とは関係ありません。
正規に入手したゲームでのみお使いください。
すべての環境での動作は保証できません。ご利用は自己責任でお願いします。
パッチの適用や利用によって生じた不具合・損害については責任を負いかねます。
念のため、ゲームのフォルダのバックアップを取ってから当てることをおすすめします。
ゲームと素材の権利は各権利者に帰属します。


------------------------------------------------------------------------
Technical notes (English)
------------------------------------------------------------------------

What is fixed
-------------
- 1996 original edition (v1.2.0): its gundam.exe is byte-identical to the
  2001 reissue, but its setup runs the game from the CD and installs
  QuickTime 2.x system-wide with qt32.exe. patch_files\import96.ps1 copies
  the disc (without setup.exe, qt32.exe, autorun.inf) into a GundamTactics96
  folder under the location picked in a folder dialog (C:\GundamTactics96
  when none is picked or with -Yes; -GameDir sets it directly; C:\G-TACT
  stays the save folder) with a SHA256 check per file, and expands the 14 QuickTime files
  the reissue ships next to gundam.exe from the SZDD (compress.exe) blocks
  inside qt32.exe, checked against the reissue hashes. Nothing is installed
  into Windows; apply.ps1 then patches the copy as usual.
- Startup: bypasses the legacy 16-bit-color (16bpp) check.
- Audio: restores BGM playback from Sound\*.MID and waveOut SE playback,
  including the WAVEHDR lifetime and MIDI polling fixes.
- BGM loop: most Sound\M*GM.MID files end their music long before the
  End-of-Track event (M02GM.MID: 36 s of music, then 264 s of silence). The
  game restarts BGM only when MCI reports the song as stopped, and the
  Windows 11 sequencer plays that silent tail in full, so the music went
  quiet for minutes. When the game opens such a file, the QTIM32 proxy opens
  a copy in `<game folder>\MidiLoop\` (or `%TEMP%\GundamTacticsMidiLoop\`
  when the game folder is read-only) whose tracks end on the last real
  event; all other bytes are identical. The song then stops at the end of
  its music and the game's own loop restarts it. The Windows 11 sequencer
  also rejects the MCI resume the game sends after the window is restored
  from minimized, which left BGM silent; the proxy continues it with a play
  from the paused position instead, given explicitly (MCI_FROM) so that the
  sequencer sends the instruments and volumes again (v1.0.15 to v1.4.2 did
  not, and the song went on as a thin piano version). To turn both off, set
  `QTIM_MIDI_LOOP_FIX=0` or put `[audio]` / `midi_loop_fix=0` in
  `qtim_compat.ini`.
- BGM loop restart (v1.3.0): when the game restarts a song that has
  played, it rewinds it with MCI_SEEK_TO_START. The Windows 11 sequencer
  then skips the note-ons of the song's first event group (M07GM.MID: 8
  notes, the first 200 ms), so every loop started with its opening cut. A
  freshly opened device plays them, so the QTIM32 proxy closes and reopens
  the same file at that rewind (and when a song ends while resumed after
  minimizing). The game's device ID is kept (translated if the new device
  gets another one). mciseq.dll waits for its own thread with Sleep(4)
  polls, which made a reopen take about 0.7 s; while the proxy reopens
  (for at most 50 ms) those polls only yield, so a reopen takes about
  1 ms. mciseq.dll is not modified on disk. To turn this off, put
  `[audio]` / `midi_restart_reopen=0` in `qtim_compat.ini` or set
  `QTIM_MIDI_RESTART_REOPEN=0`; it also needs the BGM loop fix above.
  When the game itself switches to another song (START and STOP in a
  battle), the old song goes on for a moment and a silence follows: 0.7 s
  and 1.25 s, as measured in a video of the PC version. `[audio]`
  `song_tail_ms` and `song_gap_ms` (0-5000) change them; the shortest
  possible are about 0.13 and 0.2 s. This needs the restart fix to be on.
- Movies: the 32-bit QTIM32 proxy decodes SMC video and supplies raw 8-bit
  and big-endian twos audio. Controller clock/status and controller-frame drawing stay
  real-time driven for all SMC movies. 0x38/0x2F never start audio; the first
  0x36 starts real-time audio. GetMoviePict does not touch audio.
  The sortie SMC movies use the emulated controller path and can complete
  without the legacy controller. CMGR32 is a companion proxy for the
  secondary movie-time dispatcher. Calls containing an active or retired
  proxy controller handle are safely absorbed; an ordinary/reused movie
  handle is not a binding key, and unbound 0x36/0x06 selectors are forwarded
   to the original runtimes. Decoder-backed SMC 0x12 duration handling remains
   the v1.0.7 behavior. DisposeMovie now releases proxy state and passes the
   real Movie object to the original QuickTime runtime. Pending 0x2C/0x2A paths
   are mapped only after a matching 0x02 and output-slot check, preventing
   stale-handle remaps after a failed NewMovieFromFile.
- Display: Phase 3 part b fixes the Win11 top-down DIB height interpretation
  used by the game's screen drawing. Logos, title screens, PUSH ANY BUTTON, and the
  observed 12-second screen are upright in the real-screen A/B test.
- Fades (v1.3.0): the game's palette fade (FUN_004090F0) drew 50 steps
  from 100% to 2% (fade-out) or 0% to 98% (fade-in), so a fade-out left a
  dim copy of the old screen. Phase 6 changes the loop condition (one
  byte) so it also draws the exact 0%/100% step. The steps also had no
  wait between them and finished within a few milliseconds; on a scaled
  window most of them were never shown. The QTIM32 proxy now spaces the
  steps of each fade over 50 ms (about what recordings of the 2001
  reissue on a PC show) and shows each step. `[display]` `fade_ms=0`
  restores the unpaced fade (max 2000).
- Harbor screen: Bmp\HERBOR\MUSA.DOC is 587 pixels wide (every other
  full-screen BMP is 576), and the game shrinks it with the DC's default
  BLACKONWHITE stretch mode, which ANDs 8bpp palette indices of the merged
  columns and draws 11 white/cyan/magenta vertical lines (also on the
  original OS). Phase 5 makes the game's BMP loader set COLORONCOLOR
  (resolved via GetModuleHandleA/GetProcAddress; SetStretchBltMode is not
  imported) before its StretchDIBits call. 1:1 blits are unaffected.
- Battle movies: the QTIM32 proxy performs a per-thread, 250-ms-throttled
  `PeekMessageA` with `PM_NOREMOVE` only on the UI thread that owns the saved
  controller HWND. It runs outside the state lock, preventing Windows from
  marking the game window unresponsive during long chained warship battles
  without consuming or reordering game input; an unknown/non-owner HWND is
  skipped.
- Clicks: the original game ignores a click whose message time equals the
  time of the message before it, so a click that lands in the same timer
  tick (about 15.6 ms on Windows 11) as a small mouse movement was dropped
  and had to be repeated. The QTIM32 proxy makes button/key message times
  strictly increasing (same-tick collisions are moved forward by 1 ms). The
  game's own deliberate guards (clicks ignored for 1 second after some
  screen changes, 5 seconds at the opening movie, actions that confirm on
  button release) are unchanged. GetMessageTime reports the time of the
  last message the game itself retrieved, so messages the patch or a
  window drag/menu reads on the game's thread do not move those guards
  (the opening's 5-second guard counts from the last message the game read
  before the logo). To restore the original timing, set
  `QTIM_INPUT_FIX=0` or put `[input]` / `click_fix=0` in `qtim_compat.ini`.
- Window scaling (v1.1.0): the game draws with GDI straight into a fixed
  576x416 window. The QTIM32 proxy now hands gundam.exe and the original
  QuickTime runtime a 576x416 memory DC whenever they ask for a DC on the
  main window (GetDC/ReleaseDC, and GetDCEx for QuickTime), draws the
  proxy's own SMC frames into it, and stretches it onto the real window at
  frame boundaries (DC release, message-queue polls, and after drawing has
  paused). The window is resizable and maximizable, keeps the aspect ratio
  with black bars, opens at the largest whole multiple that fits the work
  area, and Alt+Enter toggles borderless fullscreen. Mouse coordinates are
  mapped back to 576x416 in a window subclass. The game's message boxes
  (its MessageBoxA, e.g. the exit confirmation) are moved to the centre of
  the window as they open (a CBT hook on the game's thread for that call);
  Windows centres them on the screen. During movies, which do not
  read the message queue, queued title-bar/border presses are dispatched so
  the window can still be moved and resized; close, minimize, and the
  system menu still wait for the game. From v1.4.0 a title-bar drag there
  moves the window without blocking the game, so movies keep playing;
  while a border is held (USER32's modal size loop), movies the proxy draws
  keep playing and the others are paused with their sound (v1.2.2) and
  resume where they stopped. Settings in `qtim_compat.ini`
  `[display]`: `scale=auto|off|1..8` (initial size; `1` is the original
  size with scaling on; `off` keeps the
  original window and installs only the fade-pacing hook),
  `filter=auto|nearest|smooth` (auto: nearest at whole multiples, halftone
  otherwise), `fullscreen=0|1`, `fade_ms=0..2000` (default 50). From
  v1.3.0 the window is enlarged on QuickTime's first call, before its
  initialisation (which opens the MIDI device and can take a second),
  instead of after it.
  `QTIM_DISPLAY_SCALE` and `QTIM_DISPLAY_FILTER` override the INI.
- Menu bar (v1.4.0): while scaling is active the window gets a menu bar
  (exit; window size 1-4x, fullscreen, stretch filter, hide the bar,
  remember the window, reset it; screenshot of the 576x416 frame as PNG in
  Pictures\GundamTactics; open the screenshot, save and game folders and
  the INI; an about window with the version and the guide, release and
  source links, on its own thread so the game keeps running). The game
  handles no
  WM_COMMAND, so the proxy's window subclass takes the commands; Alt alone
  and F10 no longer move the keyboard into the menu (the arrow keys stay
  with the game). The menu loop is treated like a border drag (movies the
  proxy draws keep playing, the others pause and resume in step). Choices
  are saved to `[display]` (`scale`, `filter`, `menu`, `remember_window`);
  `scale=1` now means 1x with scaling on (it used to mean off).
  Shell work and GDI+ run on worker threads; the proxy's imports are
  unchanged. Under Program Files the INI is written to the user's
  VirtualStore (gundam.exe has no manifest); "open the INI" opens that copy.
- Window position and size (v1.4.0): kept in the INI's `[window]` (window
  top-left, client size, maximized), written when they change, and used at
  start instead of `scale` (clamped to the work area and moved back on
  screen when its title bar would be out of reach). `QTIM_DISPLAY_SCALE`
  turns it off.
- Displays scaled above 100% (v1.5.0): gundam.exe has no manifest,
  so Windows drew it at 96 DPI and stretched the result. While scaling is
  on, the QTIM32 proxy now makes the process per-monitor DPI aware (V2):
  sizes and multiples are real pixels, and a whole multiple stays a whole
  multiple when the window moves to a display with another scaling. Phase 8
  loads the proxy just before the main window is created (the call at VA
  0x0040F166 goes through a 16-byte code cave at VA 0x004385D0), so that
  the title bar and the menu bar get the right size too. `[window]` has a
  new key `dpi_aware`; a placement saved by an older version is converted.
  `[display]` `high_dpi=0` turns it off; `scale=off` never uses it.
- CPU load: the original game keeps one processor core busy in every scene
  because it waits by polling. The proxy rests in the waits it knows (menus,
  messages, movies, minimized); the battle map keeps its speed, which depends
  on that polling. `[display]` `idle_rest=0` turns it off; with `scale=off`
  nothing rests.
- Several copies at once (v1.4.0, opt-in): the original WinMain helper
  quits with an ERROR box when a "Gundam" window already exists, and that
  stays the default. The check runs before the proxy is loaded, so Phase 7
  sends it (jmp at VA 0x0040F114) to a 108-byte code cave at VA
  0x004384D0 that reads `.\qtim_compat.ini` `[game]` `multi_instance` with
  the game's own GetPrivateProfileStringA import; with exactly `1` the second copy
  starts, otherwise the original ERROR path runs. The setting is in the
  INI only (not in the menu); it is per game folder and applies to copies
  started afterwards.
  Copies share the save folder (see Known limitations). The proxy now finds its own game
  window per process instead of with a system-wide FindWindow.
- Window dragging while the game is busy (v1.4.0): the title bar can be
  dragged during the startup logo, QuickTime's initialisation, timed waits,
  loads, music changes and movies; a caption drag there moves the window
  without blocking the game, so movies keep playing; while the game hides
  the cursor for the logo it is shown over the title bar.
- Install folder: the original executable joined the install folder and each
  asset name in an 80-byte buffer, so a folder longer than 54 bytes failed
  with a Jfont load error or froze at START NEW GAME. The patched executable
  opens every asset relative to the game folder (`.\Bmp\...`), so the game
  can live in ordinary folders such as Documents, the Desktop, or folders
  with Japanese names.

Requirements and path restriction
----------------------------------
- Windows 11, a 32-bit game installation, and PowerShell 5.1.
- The game folder may be long or contain Japanese characters. The full path
  of every game asset must fit in 256 ANSI/MBCS bytes (Windows MAX_PATH):
  with the longest current asset (24 bytes), the folder path itself may be
  up to 230 bytes (a Japanese character counts as 2 bytes). Every character
  of the folder path must exist in the system ANSI code page (on Japanese
  Windows: Shift_JIS); the original QuickTime cannot open movies from other
  folders, e.g. ones with Korean or emoji names. The installer
  checks only game-opened assets (patch sidecars, trace files, and `.url`
  shortcuts are excluded) and refuses an overlong path before patching.
- Start the game with the game folder as its working folder (double-click
  gundam.exe, or keep a shortcut's "Start in" set to the game folder). This
  was already required by the original game.
- Close the game before applying or reverting. The patch does not require
  the legacy 16-bit-color setting. `-RegisterAppCompat` and `-RunAsAdmin`
  are available when a particular host setup still needs those compatibility
  options. When either option is used, the previous AppCompat entry (including
  its absence) is saved as `gundam_win11patch.state.json` beside the game.
  A compatibility setting made on gundam.exe's Compatibility tab before
  patching (for example `~ RUNASADMIN 16BITCOLOR WIN95`) is left untouched
  by default; its Windows 95 mode keeps BGM silent because the MIDI
  sequencer fails to open. `-ClearAppCompat` removes it after saving it in
  the same sidecar, and revert puts it back; `install.bat` asks before using
  it (with `-Yes` it does). Without a sidecar even `~ WIN95` counts as the
  user's setting. Only the per-user value is changed; a value for
  all users is reported, not changed.

Apply
-----
Double-click `install.bat` (see the Japanese guide above), or run the engine
directly from this package directory:

  powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\patch_files\apply.ps1 -InstallPath 'C:\GundamTactics'

`install.bat` finds the game folder automatically (the package folder or its
parent, then C:\Program Files\BANDAI\GundamTactics (the 2001 reissue's
default), C:\G-TACT and C:\GundamTactics96, then a 1996 disc in a CD-ROM
drive, then a folder dialog; C:\G-TACT is the save folder of both
editions), asks for confirmation, and
requests administrator rights only when the folder is not writable. The
engine strips stray quotes and trailing backslashes from -InstallPath. The
package's own files are kept in `patch_files\`, so extracting the ZIP inside
the game folder never overwrites the game's QTIM32.DLL/CMGR32.DLL. The script verifies the stock hashes, checks every
  modified byte and code cave, stages replacements atomically, and keeps the
  original executable as a verified temporary `gundam.exe.orig`.
  `-RegisterAppCompat` and `-RunAsAdmin` refuse to overwrite an unrelated
  AppCompat value that has no sidecar; a plain apply (v1.4.1 refused this
  too) and `-ClearAppCompat` do not. Only gundam.exe's own value is written;
  the other programs' compatibility settings are kept (v1.4.1 and earlier
  recreated the Layers key empty when writing a value). A failed transaction
  restores all files, registry state, and the sidecar.

Updating from v1.0.2-v1.0.16, v1.1.0 or v1.2.0-v1.4.2: run the new apply.ps1 on the
patched folder.
It rebuilds gundam.exe from the verified `gundam.exe.orig`; no revert is
needed first. A QTIM32.DLL proxy from v1.0.10-v1.4.2 and the CMGR32.DLL
proxy of v1.0.10-v1.4.2 are replaced in place (QTIM32R.DLL and CMGR32R.DLL
must still be the verified original runtimes). To move the game
to a longer folder, move the whole folder
(including `gundam.exe.orig`, QTIM32R.DLL, and CMGR32R.DLL) after applying.

Revert
------
With the game closed, double-click `uninstall.bat`, or run:

  powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\patch_files\revert.ps1 -InstallPath 'C:\GundamTactics'

Revert restores the original executable, QTIM32.DLL, and CMGR32.DLL, verifies
all three hashes, removes the temporary QTIM32R.DLL and CMGR32R.DLL runtime
backups, removes the hash-verified
`gundam.exe.orig` and the proxy-generated `MidiLoop\*.MID` copies, and restores the AppCompat state recorded in
`gundam_win11patch.state.json`. The sidecar is removed after a successful
restore. Without a sidecar the AppCompat value is left untouched (the
package writes a value only together with a sidecar, and the Compatibility
tab writes `~ WIN95` too); with one, a value other than the package values
that the user set after applying is also kept. Neither makes the revert fail.

Known limitations
-----------------
- The three Cinepak (`cvid`) movies are not natively decoded. They remain on
  the original QuickTime controller path; QuickTime 2.x is not patched.
- A frame that cannot be decoded is shown black so game progress is preferred.
- `QTIM_COMPAT_TRACE`, `QTIM_GDI_TRACE`, and related debug/trace behavior is
  OFF by default. Enable compatibility tracing with the
  `QTIM_COMPAT_TRACE=1` environment variable, or place `qtim_compat.ini` in
  the game folder with `[trace]` and `enabled=1`. The proxy reads the INI from
  the directory containing its DLL (normally the game folder), falling back
  to the absolute current directory; the environment variable takes
  precedence. Controller result lines are throttled to frame changes or one
  line per 250 ms.
- For a reproduced silent-BGM case, enable `QTIM_COMPAT_TRACE=1` and
  `QTIM_MCI_TRACE=1`. Add `QTIM_COMPAT_SELFTEST=1` to verify the hook path
  without needing to reach the game's BGM screen (or set `[trace] enabled=1`
  and `mci=1` in `qtim_compat.ini`) and send `qtim_compat_trace.log`. MCI
  trace lines record
  the command, result, mode changes, game BGM state, MIDI device, and
  suppressed-poll count without changing MCI arguments or return values.
  Repeated STATUS/MODE rows are suppressed only for a complete matching key
  `(device, command, result, mode, state, midi)` and emit a five-second
  heartbeat. With all three environment variables, the self-test emits an
  `mci` row for device 0 / `MCI_STATUS` / `MCI_STATUS_MODE`, checks the original
  `MCIERR_INVALID_DEVICE_ID` (257) result, and logs
  `mci_hook_selftest=PASS`. This self-test row verifies hook forwarding and is
  not the game's actual BGM MCI sequence, which remains a user-side capture
  after advancing past the title screen. The MCI hook is installed whenever
  the BGM loop fix or MCI tracing is enabled; the trace rows show the
  game's own calls, and `midi_loop` / `midi_resume` / `midi_restart` rows
  show what the proxy changed.
- Copies of the game running at the same time share the save folder
  (`Gundam.ini` DataDir, both editions): saving into the same slot from two
  copies keeps the later save, and a copy lists the saves only when it
  starts. Each copy opens at the last remembered window position.
- Part a of the Phase 3 experiment is not included: it was rejected because
  real-screen A/B testing reversed the PUSH layer. The release contains part
  b only.

Reference SHA256
----------------
Stock gundam.exe:
  38bde2e4513c665d1425fd00203d0000001c5b81bc37899507b6ef7129f238d3
Patched gundam.exe (Phase 1 + 2 + 3b + 4 + 5 + 6 + 7 + 8):
  385b2161c197028c039c22942c7fde4a3a7b2143ef8973cabeebc437d2d4c048
The patched gundam.exe changed in v1.5.0 (Phase 8).
Previous patched gundam.exe (accepted for upgrade):
  v1.4.0-v1.4.2:   77a2b963068f4a1b794bea234b737d1c28770a5615b1d788d6b77306c21771cd
  v1.3.0:          505f1e8ac4746c82045ff4901975476273915ad67477e790dc9c957543909238
  v1.0.16-v1.2.2:  607299a2cd7d5aeb1375cd838cd343cd81f9289311cea659d100c700d4035ec4
  v1.0.13-v1.0.15: c693d60b73cbba731dbacbea255e845e97a0dae95cc80812316a5795e4f15942
  v1.0.2-v1.0.12:  82c92402ac9c9282992d3c343dbb7c62463a3a5e58569ff845670bf166b867d4
Stock QTIM32.DLL:
  dbbe7e208955c0173d2a41a8873d1ccdacdca96e42948f861768e1dde3afc77f
Release QTIM32.dll proxy:
  ea718f1fcdc18809b8b1d6c1133ded99b4a241975960158642d2ba9955ef45ac
Stock CMGR32.DLL:
  9fc00aece0c9db38b7e7001d261a060567eb035a343f4d833e58fd163e80f9e4
Release CMGR32.dll companion proxy:
  4b99200a9c093696bb1e83c217c198314364a51cb526b186faef35f0b75d25a2

Distribution contents
---------------------
install.bat, uninstall.bat, README.txt, CHANGELOG.txt, checksums.txt, and
patch_files\ (install.ps1, apply.ps1, revert.ps1, import96.ps1, QTIM32.dll,
CMGR32.dll). Original game files, patched executables, and MOV assets are
intentionally excluded.

Disclaimer
----------
This is an unofficial fan-made compatibility patch, not affiliated with the
rights holders or publishers of the game. Use only with a copy of the game
you are entitled to use. The patch is provided as is, without warranty, and
is not guaranteed to work in every environment; use it at your own risk. The
author is not responsible for any problems or damage caused by applying or
using it. Keep a backup of the installation and the original media; the game
and its assets remain the property of their respective copyright holders.
