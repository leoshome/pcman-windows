# PCMan LITE 測試

## 自動測試索引

由儲存庫根目錄執行。日常開發先跑對應功能，變更共用收字或畫面模型時再跑跨層測試。合併前可用 Win32 Debug、Release 做完整回歸。

| 測試專案（Tests 目錄） | 驗證範圍 |
| --- | --- |
| UnitTests | 純標頭單元測試（單一 exe）：CSI／控制字串與分段解析；OSC 8 目標和列範圍；字寬、原始列與儲存生命週期；串流解碼及跨封包邊界 |
| WindowsTerminalRowTests | 使用正式 Windows 碼頁與 UAO 表驗證列投影 |
| TerminalBoundaryTests、SynchronizedOutputTests | 正式收字與游標、折行、編碼切換；同步快照與可讀時機 |
| Sgr66Tests、ArticleProgressTests | ANSI 色彩與選單資源；文章進度、跨頁與文字匯出 |
| KeepAliveTests | Keep-Alive 協商、計時與設定相容性；自動回覆觸發器的比對與次數移除 |

在 Visual Studio Developer PowerShell 建置同組態主程式後，再建置與執行對應測試。例如：

```powershell
MSBuild PCMan.sln /p:Configuration=Debug /p:Platform=Win32
MSBuild Tests/TerminalBoundaryTests.vcxproj /p:Configuration=Debug /p:Platform=Win32
./Tests/bin/Debug/TerminalBoundaryTests.exe
```

一次建置並執行全部自動測試 (約 2 分鐘，GitHub Actions 也使用此腳本)：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File Tests/Run-Tests.ps1 -Configuration Release
```

`Sgr66Tests` 會讀取同組態 PCMan 的選單資源。`WindowsTerminalRowTests` 需要字碼表目錄參數，例如 `./Tests/bin/Debug/WindowsTerminalRowTests.exe Lite/Data`。各模型的規格見[終端機行為](../Docs/Terminal-Model.md)。

| PowerShell 入口 | 用途與執行時機 |
| --- | --- |
| `Test-CprLoopback.ps1 -Configuration Debug`（或 Release） | 關閉 PCMan 後執行；啟動隔離的正式執行檔，驗證啟動選單、本機 TCP 的 CPR 回覆與跨分頁切換。 |
| `Test-ColorClipboard.ps1` | 靜態檢查選單與剪貼簿呼叫是否接到指定方法。實際 Windows 剪貼簿互通另做人工驗收。 |
| `Test-TerminalBoundaryFixture.ps1`、`Test-Sgr66Fixture.ps1` | 自動檢查本機測試站腳本的輸出與流程。 |
| `Start-*.ps1`、`New-*VisualFixture.ps1` | 人工測試站或離線畫面產生器。邊界測試使用 `Start-TerminalBoundaryFixture.ps1`；第二個埠可指定 `-Port 22308`。 |
| `Extract-*Methods.ps1`、`Sgr66FixtureHelpers.ps1` | 測試建置與腳本使用的輔助檔，無須個別執行。 |

PR #15 已啟用普通 CSI 6n 回覆，實站及本機測試範圍見[目前進度與待辦](../Docs/PTT-Compatibility-Checklist.md#目前進度與待辦)。SGR Mouse 仍暫緩。人工回歸入口見[本機人工測試站](#本機人工測試站)及[PTT 新介面](#ptt-新介面人工回歸)。

## 自動測試

使用 Visual Studio Developer PowerShell，在專案根目錄執行：

```powershell
MSBuild Tests/UnitTests.vcxproj /t:Rebuild /p:Configuration=Debug /p:Platform=Win32
./Tests/bin/Debug/UnitTests.exe
MSBuild Tests/UnitTests.vcxproj /t:Rebuild /p:Configuration=Release /p:Platform=Win32
./Tests/bin/Release/UnitTests.exe
```

`UnitTests` 由 `AnsiSequenceParserTests`、`OscHyperlinkTests`、`TerminalCellModelTests`、`EncodedTextDecoderTests` 四個來源檔組成，依序執行，任一失敗即回傳非零。

測試直接包含正式程式使用的 `Lite/AnsiSequenceParser.h`，不是另外模擬一份解析器。
檢查既有指令分派、所有私有前綴與 final byte 組合、中間字元、未知指令、
63-byte 容量界線、數字超出 32767、ESC 重啟、CAN／SUB 取消、內嵌 C0、
中文編碼位元組、每個可能的兩段切割位置及逐位元組輸入，以及不同連線的狀態隔離。
過長、超出數字上限或不支援的序列會整段忽略，不執行截斷後的內容。

OSC 測試涵蓋 ST 所有切點、BEL、CAN／SUB、未知 OSC、內嵌 CSI／DEC2026、高位元組、
未終止與 1 MiB 輸入，以及每連線隔離和 Reset。最多保留 4096-byte 命令；超長仍吸收到結尾，不建立截斷網址。
2026-10-17 最終版：Debug／Release 各通過 OSC 目標 1,343、解析器 11,451、Keep-Alive 2,318、同步 100、文章 810 項。

OSC 目標與畫面範圍（`OscHyperlinkTests.cpp`，同樣由 `UnitTests` 執行）：

使用正式 `AnsiSequenceParser.h`／`OscHyperlinks.h`，不開啟瀏覽器；驗證 HTTP／HTTPS、非法協定、
顯示網址與真正目標不同、相鄰／多位元組標籤、覆寫與搬移、快照、重設與 URL 額度。
這些不直接操作 MFC 滑鼠／繪圖，實際點擊與右鍵選單使用下方人工驗收。

此測試驗證解析結果，**不等於驗證 MFC 畫面繪製或實際 Telnet／WSS 連線**。
完整程式另以 `PCMan.sln` 的 Debug／Release Win32 組態編譯。

## 人工離線測試

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File Tests/New-CsiVisualFixture.ps1
```

1. 開啟剛編譯的 PCMan。
2. 使用「ANSI編輯 → 開啟舊檔」，開啟 `Tests/fixtures/CsiCompatibility.ans`。
3. 第 3 行 `RED BEFORE` 與 `RED AFTER` 應同樣為紅色。
4. 第 4 行的綠色 LEFT／RIGHT 應在同一行，第 5 行青色亦同。
5. DEC2026、MOUSE、LONG CSI、CPR 各行不應出現多餘控制碼文字。
6. RESTART 行應顯示綠色 `GREEN OK`，最後可見 `END`。

其中第 3 行可重現舊版把 `ESC[>4;2m` 誤當 SGR 重設顏色的問題；
第 4／5 行檢查未知指令不能誤移游標。畫面測試不驗證網路分段，
分段處理由上述自動測試涵蓋。不要將測試檔貼上／傳送至 BBS。

## 本機人工測試站

修改對應功能後使用。腳本只負責產生畫面，是否正確須由使用者對照下列預期結果。

共同注意事項：

- 一次只執行一個 PCMan，Debug 與 Release 分開測試。
- 先執行腳本，再於 60 秒內建立新的 Telnet 連線。使用 Big5、80×24。
- 測試站只監聽 127.0.0.1。不要使用含帳密、自動登入、巨集或觸發器的站台設定，也不要輸入帳密。
- 依提示在 PowerShell 視窗按 Enter，再切回 PCMan 觀察。
- 不要將測試檔貼到或傳送至 BBS。

### 同步更新

```powershell
powershell -NoProfile -File Tests/Start-SyncOutputFixture.ps1
```

連線到 `telnet://127.0.0.1:22326`。

| 情境 | 預期結果 |
| --- | --- |
| A：沒有同步指令 | 約 1 秒內上半為 NEW、下半為 OLD，之後全部變成 NEW；這是對照組 |
| B：有同步指令，重複三次 | 先維持整頁 OLD，再一次變成 NEW，中間沒有混合畫面 |
| C：不送結束指令 | 約 2～3 秒後顯示更新一半的內容；4.5 秒後補送結束，畫面恢復正常 |
| D：同步期間縮放視窗或切換分頁 | 舊快照可以重畫，結束後更新 |
| E：同步期間斷線 | 畫面不會永久停住；重新執行腳本後可再連線 |

### OSC 8 超連結

離線畫面：執行下列指令，再以 Big5 的 ANSI 編輯器開啟 `Tests/fixtures/OscCompatibility.ans`。

```powershell
powershell -NoProfile -File Tests/New-OscVisualFixture.ps1
```

| 列 | 預期結果 |
| --- | --- |
| 3 | `ST: BEFORE LABEL AFTER`；右鍵複製 LABEL 得到 `https://example.com/?pcman=osc8-target` |
| 4 | `BEL: LABEL END`，不顯示網址或 `8;;` |
| 5～7 | UNKNOWN、INJECT、LONG 後只有 `OK`，其他列沒有被清除 |
| 8 | `CANCEL: CAN OK \| SUB OK` |
| 9 | `RED LABEL` 為紅色，後面的 `NORMAL` 為普通色 |
| 10 | BLOCKED 不可開啟，也沒有連結目標 |
| 11 | OVERRIDE 右鍵複製得到第 3 列的目標，不是畫面上的網址 |
| 12 | `ABXDE`；AB、DE 有連結，X 沒有 |
| 13 | ERASE 沒有殘留連結 |
| 14 | `A  BCDE`，空隙不可點擊 |
| 15 | `ADE`，三個字都可點擊 |
| 16 | 每個中文字都指向同一個目標 |
| 17 | FIRST 與 SECOND 分別是 HTTPS 與 HTTP 的不同目標 |

最後應看到 `END`，且沒有任何隱藏內容漏出。關閉超連結下劃線後，點擊與右鍵複製仍要正常。

連線畫面：執行下列指令，連線到 `telnet://127.0.0.1:22328`。

```powershell
powershell -NoProfile -File Tests/Start-OscHyperlinkFixture.ps1
```

| 情境 | 預期結果 |
| --- | --- |
| A：逐位元組輸出 | LABEL 可點擊，不合法的協定不可點擊 |
| B：同步更新 | 先複製到 `?frame=old`；同步期間不可點擊；結束後 NEW 的目標為 `?frame=new` |
| C：捲動 | 連結跟著標籤移動，歷史畫面、切換分頁與縮放後仍正確 |
| 最後：以未結束的 OSC 斷線 | 重新執行並連線後文字正常，不沿用舊目標，也不會持續吞字 |

### SGR 66

離線畫面：執行下列指令，在 `Tests/fixtures/` 產生三個 CP950 檔案，再以 Big5 的 ANSI 編輯器開啟 `Sgr66Compatibility.ans`。

```powershell
powershell -NoProfile -File Tests/New-Sgr66VisualFixture.ps1
```

| 列 | 預期結果 |
| --- | --- |
| 3 | 中文字左半亮白、右半亮黃 |
| 4 | 左半亮白、右半不亮的紅色 |
| 5 | 第一個字左紅右綠，第二個字全綠 |
| 6 | 左半亮白、藍底、閃爍；右半不亮的紅色、黃底、不閃爍 |
| 7 | X 紅色、Y 綠色 |
| 8 | 舊式色碼的雙色與第 3 列相同 |
| 9 | 保留紅底空白 |
| 10 | 回到正常顏色 |

另外檢查：

1. 選「SGR 66 相容格式」，將上述各列彩色複製到另一個 ANSI 編輯器分頁，雙色維持不變。正常、反向與矩形選取都要測；只選到半個字時應略過該字。
2. 另存新檔後重開，文字與雙色不變。改用「傳統 Big5 格式」另存，也要能正確讀回。
3. 重新啟動程式後，輸出格式設定仍在，且格式子選單只出現一次。

連線畫面：執行下列指令，連線到 `telnet://127.0.0.1:22366`。

```powershell
powershell -NoProfile -File Tests/Start-Sgr66Fixture.ps1
```

| 情境 | 預期結果 |
| --- | --- |
| A：接收顯示 | 雙色正確，下一個字不沿用左半顏色 |
| B：同步重畫 | OLD 紅／綠一次變成 NEW 藍／黃，沒有混合畫面 |
| C：手動貼上 | 先選「SGR 66 相容格式」，從 `LegacySplitPicture.ans` 彩色複製整段「中 PICTURE」並貼上，PowerShell 顯示 `PASS C`。輸入 `S` 可略過，但不算通過 |
| D：以未使用的 SGR 66 狀態斷線 | 重新執行並連線後，標題為正常顏色 |

若要測試「從檔案貼上」，重跑腳本並在 C 改用該功能選取 `LegacySplitPicture.ans`。

UTF-8 連線畫面：執行下列指令，編碼選 UTF-8，連線到 `telnet://127.0.0.1:22367`。畫面上每列都附有預期的顏色，按 Enter 可重畫。

```powershell
powershell -NoProfile -File Tests/Start-Sgr66Utf8Fixture.ps1
```

要比較兩個版本，可加上 `-Launch 舊版\PCMan.exe,新版\PCMan.exe`，腳本會依序啟動並在畫面標示資料夾名稱。兩份程式的 `Config.ini` 都要設 `multiple_instance=1` 與 `saved_charset=5`。

### 折行與捲動區

```powershell
powershell -NoProfile -File Tests/Start-TerminalBoundaryFixture.ps1
```

連線到 `telnet://127.0.0.1:22307`。

| 情境 | 預期結果 |
| --- | --- |
| A：關閉折行 | 第 3 列最右四格為 `ABCG`，第 4 列不變 |
| B：開啟折行 | 第 6 列最右為 `ABCD`，第 7 列開頭為紅色 `EFG` |
| C1：設定捲動區 | `HOME` 出現在第 1 列第 1 欄 |
| C2：區內捲動 | 只有第 2～22 列上捲，第 22 列為 `NEW BOTTOM` |
| C3：區外換行 | `OUTSIDE` 出現在最後一列，捲動區不動 |
| D：重設捲動區 | `RESET HOME` 從第 1 列第 1 欄開始 |
| E：列數改為 32 | `RESIZE TOP MUST SCROLL` 捲出畫面，第 32 列為 `RESIZE BOTTOM` |

E 要從「選項 → 修改目前連線的設定值 → 站台選項」把「列數」改成 32，再到 PowerShell 輸入 `32`。必要時先取消「使用『PCMan 各項設定』中的全域設定」。
拖曳視窗或修改全域預設，都不會改變目前連線的列數。若設定錯誤，請重新執行腳本並重新連線。

測完後重跑腳本並重新連線，確認不沿用舊的捲動區與折行模式。
較大的畫面可用 `-Width 120 -Rows 32` 或 `-Width 160 -Rows 64`，PCMan 的連線尺寸必須與參數一致。

## 人工連線回歸測試

Debug 與 Release 分別登入 PTT／PTT2（不要同時執行兩個版本）：

- 登入前後無控制碼殘字、閃退或停滯。
- 看板清單、文章、上下頁切換及返回選單的顏色、游標位置正常。
- 中文／日文字顯示與選取複製沒有新增異常。
- 既有滾輪與右鍵功能保持原狀。

正常瀏覽預期與原先相同；不能只因畫面正常，就宣稱所有未知指令均已相容。
CSI 調整本身不處理文章複製；後續安全修正與測試見下方章節。

## Keep-Alive 自動測試

在 Visual Studio Developer PowerShell 執行：

```powershell
MSBuild Tests/KeepAliveTests.vcxproj /t:Rebuild /p:Configuration=Debug /p:Platform=Win32
./Tests/bin/Debug/KeepAliveTests.exe
MSBuild Tests/KeepAliveTests.vcxproj /t:Rebuild /p:Configuration=Release /p:Platform=Win32
./Tests/bin/Release/KeepAliveTests.exe
```

測試包含正式 KeepAlive／設定值解析 helper，建置前從正式 `TelnetConn.cpp` 擷取
`ProcessData`、`OnIAC`、`Send` 方法，在替代傳輸與畫面接收端中驗證。
涵蓋原始 `FF FD 06`、WILL／WONT 回覆的所有兩段切割與逐位元組接收、
不回 DONT、不產生文字、既有協商、計時重置、主機辨識、非法設定值及儲存往返。
此測試不是實際 WSS／Telnet 連線，也不取代 MFC 設定頁的儲存／繼承驗收。
2026-09-28：Debug／Release 各通過 884 項；CSI 各 8,896 項仍通過。

## Keep-Alive 人工驗收

由使用者操作；不要同時開啟安裝版與測試版，以免單一執行個體機制切回舊程式。
先備份平常使用的設定。直接從下列建置目錄執行，保留原目錄附屬檔案，勿只複製 EXE：

- Debug：`Lite/Debug/PCMan/PCMan.exe`
- Release：`Lite/Release/PCMan/PCMan.exe`

獨立 `Tests/bin/UiSmoke` 副本曾出現 Runtime Library 提示，原因未確認，請勿用它驗收。
若上述正常輸出目錄也出現提示，先停止測試並提供完整截圖（含檔名／行號），不要略過錯誤。

### 1. 設定畫面與驗證

開啟全域設定中的「站台選項」，檢查：

1. 「連線保持（防閒置）」、秒數、方式、字串、提示文字及原有下方設定均可見，無重疊／截斷。
2. 選擇「自動判斷」：字串可編輯；提示 PTT 用協定、其他站台沿用字串。
3. 選擇「TIMING-MARK」：字串停用，但原內容保留。
4. 選擇「自訂字串」：字串可編輯，提示可能干擾操作；說明指出留空不傳送資料。
5. 取消啟用：秒數／方式／字串停用；重新啟用後依所選方式恢復。
6. 啟用功能時，依次輸入空白、0、29、86401，再按確定或切換頁籤：應阻止離開並提示有效範圍。
7. 30、180、300、86400 應可接受；最終恢復 180 秒與自動判斷。無須實際等待 86400 秒。
8. 儲存並重新開啟設定／程式：秒數、方式與原字串應保持。

### 2. 個別站台與舊設定

1. 在個別站台設定勾選「使用全域設定」：相應欄位停用，值依全域設定顯示。
2. 取消繼承、改為 TIMING-MARK／300 秒，儲存後重開：個別值保留，全域值不被修改。
3. 恢復繼承，確認跟隨全域；完成後恢復原本需要的配置。
4. 使用尚未由新版儲存的舊設定備份時，缺少新模式應顯示自動判斷，原字串保留。
   自訂站台缺少模式亦採自動；設定為繼承者以全域模式為準。

### 3. PTT／PTT2 連線

先以平常使用的 WSS、180 秒、自動模式驗證；設定修改後重新連線，確保套用到新連線。
使用 `ptt.cc`／`ptt2.cc` 或其子網域可自動辨識；若用 IP／其他別名，明確選 TIMING-MARK。

1. 登入後停在看板列表，記住選取列，完全不操作至少 200 秒：選取列不應自行移動，也不應出現控制碼殘字。
2. 在不送出的搜尋／輸入框輸入少量測試文字，停留至少 200 秒：文字、游標不應被插入／改動；完成後取消。
3. 若要測編輯器，使用可安全取消的草稿，等待至少 200 秒：不應移動游標、改動內容或送出文章；勿發表測試內容。
4. 停在文章畫面超過兩個週期（約 6～7 分鐘）：不應自動翻頁、卡住或新增控制碼文字，之後按鍵仍正常。
5. 關閉保持連線、重新連線後，正常瀏覽仍應可用。單靠「沒斷線」無法證明功能已關閉或封包正確。
6. Debug 與 Release 分別執行；如平常也用 Telnet 或 PTT2，再對應重複連線測試。

正常畫面預期沒有明顯變化，改善是閒置時不再模擬方向鍵。
畫面正常不能單獨證明每個封包或每種網路環境正確；精確位元組由自動測試驗證，
實際網路傳輸／站台回覆仍需另外追蹤才可確證，也不保證永不斷線。

回報時請列出：Debug／Release、PTT／PTT2、WSS／Telnet、選擇模式、間隔、
通過的測試編號，以及異常截圖（遮蔽帳號、私人內容）。

## 文章複製自動測試

```powershell
MSBuild Tests/ArticleProgressTests.vcxproj /t:Rebuild /p:Configuration=Debug /p:Platform=Win32
./Tests/bin/Debug/ArticleProgressTests.exe
MSBuild Tests/ArticleProgressTests.vcxproj /t:Rebuild /p:Configuration=Release /p:Platform=Win32
./Tests/bin/Release/ArticleProgressTests.exe
```

測試正式解析 helper，並擷取正式 `GetArticleProgress`、`IsEndOfArticleReached`、
`CopyArticle`、`ContinueCopyArticle` 方法。UI、網路、ANSI 文字產生及剪貼簿完成端使用替身。
日文轉碼回歸另擷取正式 `CopyArticleComplete`、`DecodeText`、`Big52Ucs2`，
使用隨附的 `Lite/Data/B2U` 字碼表驗證完成端輸出的 Unicode；請從專案根目錄執行。
涵蓋「ブルアカMAD音楽祭」、Big5／UAO 與 UTF-8、ANSI 控制碼保留、取消不覆寫，
以及 ANSI 編輯器仍接收原始位元組。Windows 剪貼簿 API 與編輯器 UI 使用替身，不會更動實際剪貼簿。
包括無 NUL 輸入、保護記憶體頁邊界、空白／缺少符號／超大數字／非法百分比、
Big5／UTF-8 行單位、不完整單位、右側提示、不完整底列逐段更新、重複／異常跳行、
單頁完成、增加一／兩行、純文字與帶色路徑。不等於實際 MFC、WSS 或剪貼簿驗證。

新增 `InterfaceRegression`：以公告格式合成新舊列表標籤、中文閱讀進度及動態提示，
檢查 Big5／UTF-8 位元組、80／120 位元組邊界及可見底列之外的干擾資料。
不是實際站台畫面錄製，也不驗證終端機 UTF-8 顯示欄寬、鍵鼠操作或觸發器。

## 文章複製人工驗收

Debug／Release 分開執行；使用原建置目錄，不需調整防閒置設定。
請先備份剪貼簿中需要保留的內容。PTT 的 WSS 為主要驗收項目，PTT2／Telnet 有使用再測。

1. 單頁短文章：進入文章、按 Home 回到開頭，執行整篇文章複製，貼到本機記事本。
   應完成且不多送方向鍵；內容不含底列操作提示。
2. 多頁文章：從 Home 開始複製，檢查開頭、跨頁交界、最後一行與推文是否有重複或遺漏。
   下載過程請勿另外按上下鍵／改變視窗尺寸；完成後應停在文章末端。
3. 帶 ANSI 複製／下載至 ANSI 編輯器：重複短／長文章，檢查文字完整與色彩。
4. 在看板列表而非文章中執行：應提示無法辨識，不自行翻頁，也不覆寫原剪貼簿。
5. 在較長文章下載中按取消：應停止後續送鍵、不把部分內容當完成；重新從 Home 複製應可正常進行。
6. 若連線較慢或遇到不完整底列，應等待而非閃退、狂送按鍵或提早完成；可取消後回到文章畫面重試。
7. 如有使用「播放動畫」，確認一般文章仍可推進，到末端停止；不在文章畫面時不得持續送鍵。
8. 日文轉碼：找含「ブルアカMAD音楽祭」或其他日文的文章，從 Home 開始整篇複製，
   貼到記事本，確認與一般選取複製／右鍵搜尋的字元一致，不再出現方框或私人使用區錯字。
   單頁與多頁各測一次，並確認中文、英文及換行正常。
9. 同一篇文章執行帶 ANSI 色碼複製及下載至 ANSI 編輯器，確認前者日文正確且仍含控制碼
   （記事本不會呈現色彩），後者文字與色彩正常；取消下載不應覆寫原剪貼簿。

目前採保守辨識：需有 `(百分比%)` 及 `起始~結束 行`；橫向捲動／其他 BBS 不相容底列
可能拒絕啟動或等待，請提供底列截圖再評估支援，不要據此宣稱所有 BBS 相容。
後續已加入 DEC2026 同步期間暫停擷取的保護，但逾時／未送同步指令時仍不保證畫面完整；
本功能不等同於任意輸出的完整交易同步。
若等待超過正常更新時間可直接取消，不需一直等。回報請附組態、站台、連線方式及出問題的底列截圖。

## PTT 新介面人工回歸

PTT 更新列表、標題列或底列後使用。只瀏覽畫面，不發文、不刪除資料，也不進板主編輯模式。
標籤文字、按鍵提示與欄位空白可能隨站台更新，不能單憑這些差異判定異常。

| 編號 | 操作 | 預期結果 |
| --- | --- | --- |
| R1 | 主選單與子選單來回切換 | 標題與底列沒有殘字，操作正常 |
| R2 | 在我的最愛、分類、看板列表移動及進出 | 選取列、Enter 進入與左鍵返回正常 |
| R3 | 在文章列表搜尋標題，各測有結果及無結果 | 畫面正常；無結果時沒有 `>` 游標是站台預期行為 |
| R4 | 從無結果的列表離開 | 回到原列表，不閃退或卡住，也沒有開始複製文章 |
| R5 | 瀏覽信箱與精華區 | 畫面與移動正常；不需為了測試清空資料 |
| R6 | 在看板內按 `i`，分別以 `q` 和左方向鍵離開 | 兩種方式都能返回；Space／PgDn 是翻頁 |
| R7 | 閱讀短、長文章，並做純文字與帶色複製 | 內容完整，步驟見上方文章複製人工驗收 |
| R8 | 選取中文與日文並貼到記事本，使用滾輪與手勢 | 顯示、選字與游標正常；開啟與關閉滑鼠瀏覽模式分別比較 |
| R9 | 使用較寬終端機時，重測列表及文章 | 欄位與提示可能增減，畫面不應錯位 |
| R10 | 檢查自己的觸發器與巨集條件 | 找出依賴舊文字、空白或色碼的規則，見[自訂觸發器](../Docs/PTT-Compatibility-Checklist.md#自訂觸發器) |

2026-09-28 使用者回報 R1～R8 正常；R9、R10 未使用，記為 N/A。
回報時請附組態（Debug／Release）、站台與連線方式、通過及未測的編號，以及異常畫面截圖；截圖請遮蔽帳號與私人內容。
