# PTT 相容性：現況與待辦

最後更新：2026-12-20。範圍：PCMan LITE。

本文件只記錄目前狀態、待辦與公告依據。各階段的測試次數與歷史紀錄請查 git 歷史。
公告日期不等於站台實際部署日期；自動測試與人工驗收分開記錄。

## 目前進度與待辦

### 已完成

| 項目 | 目前行為 | 詳細文件 |
| --- | --- | --- |
| CSI 解析 | 未知或不支援的序列安全略過；支援分段接收，並限制長度與數值 | [測試說明](../Tests/README.md#自動測試) |
| Keep-Alive | 支援 TIMING-MARK，設定方式見下方 | [測試說明](../Tests/README.md#keep-alive-自動測試) |
| 整篇文章複製 | 依底列進度判斷完成，支援日文及 UTF-8，含色與不含色皆可 | [測試說明](../Tests/README.md#文章複製自動測試) |
| DEC2026 同步更新（PR #6） | 同步期間顯示快照並暫停擷取，逾時自動解除 | [行為規則](Terminal-Model.md#dec2026-同步更新) |
| OSC 8 超連結（PR #8） | 只接受 HTTP／HTTPS；支援點擊、下劃線與右鍵複製網址 | [行為規則](Terminal-Model.md#osc-8-超連結) |
| SGR 66 一字雙色（PR #9） | 支援 Big5 匯出、貼上與讀回；UTF-8 以單色顯示 | [行為規則](Terminal-Model.md#sgr-66-一字雙色) |
| DECAWM、DECSTBM（PR #10） | 支援每連線折行切換與捲動範圍；VCOL 不需修改程式 | [行為規則](Terminal-Model.md#折行與捲動區) |
| UTF-8 畫面格與 CPR（PR #15） | 依字寬定位並回覆普通 `CSI 6n`；PTT 登入探針在 Big5 回第 3 欄、UTF-8 回第 2 欄 | [回覆政策](Terminal-Model.md#cpr-回覆) |
| 新介面回歸 | 2026-09-28 R1～R8 正常；R9、R10 未使用，未測 | [人工回歸](../Tests/README.md#ptt-新介面人工回歸) |
| 帳號用語統一（2026-12-20 公告） | 只改文字。程式沒有比對相關字串，不需修改；使用者自訂的觸發字串可能要更新 | 下方「自訂觸發器」 |

### 待辦與暫緩

| 項目 | 狀態與下一步 |
| --- | --- |
| SGR Mouse | 暫緩。需先協調站台滑鼠回報與選字、右鍵、滾輪；目前忽略模式指令 |
| UTF-8 半字雙色 | 選配，現行採單色 |
| 觸發器比對 | 未處理。`memstr` 在搜尋字串長於緩衝區時，會先算出超出陣列範圍的指標；跨區塊比對與去重另行評估 |
| 資源檔編碼 | C/C++ 檔案已轉為 UTF-8。`Resource/Common.rc`、`Resource/Lite.rc` 仍為 CP950；轉換時須一併調整 `code_page`，並確認資源編輯器可讀回。不可直接套用全域 `/utf-8`，它會改變窄字串的執行編碼 |
| Keep-Alive 未回覆時斷線或自動重連 | 未實作，另行評估。公告說明 WONT 是正常回覆，不代表連線失敗 |
| 黑名單、短網址設定 | 維持暫停 |

### 尚無驗收結果的人工項目

- 常用字串：按 Ctrl+Enter 新增，貼上帶色的「ブルアカMAD音楽祭」，核對文字、色碼與 ANSI 勾選；重開後再核對，並以本機 ANSI 編輯器確認送出結果。測試請用本機設定，避免改到版控內的預設 `FUS`。
- Big5 右邊界：執行 `powershell -NoProfile -File Tests/Start-TerminalBoundaryFixture.ps1 -Big5EdgeOnly`，以 Big5、80×24 連到 `telnet://127.0.0.1:22307`。第 4 列開頭應為「中X」，第 6 列末欄應為「!」。

## 已知限制

- 以 UTF-8 連線時，登入畫面可能短暫亂碼後恢復。
- 以 UTF-8 連線並等登入畫面出現後，才改成 Default，登入仍會亂碼。請在連線前選好編碼。
- 整篇文章複製依賴底列的百分比與「起始~結束 行」；格式不符時會拒絕啟動或等待。
- 終端範圍為 40～160 欄、24～64 列。

## Keep-Alive 設定

| 方式 | 行為 |
| --- | --- |
| 自動（預設） | `ptt.cc`、`ptt2.cc` 及其子網域使用 TIMING-MARK，其他主機使用自訂字串 |
| TIMING-MARK | 固定送出 `FF FD 06`；以 IP 或其他網域別名連 PTT 時使用 |
| 自訂字串 | 固定送出使用者設定的字串，連 PTT 時可能干擾操作；留空則不送 |

預設啟用，間隔 180 秒；有效範圍 30～86400 秒，建議 180～300 秒。

## 自訂觸發器

觸發器比對原始接收資料的位元組，不是解碼後的畫面，也不支援正規表示式。文字、空白或色碼改變，或資料被切成兩段時，都可能不觸發。下列公告可能影響自訂規則：

- 2026-12-20 帳號用語：例如「請輸入兩階段(2FA)驗證碼」改為「請輸入兩步驟驗證碼」、「認證碼」改為「驗證碼」。
- 新介面與 VCOL：列表標籤、主選單底列與欄位空白已改變；看板資訊改以 `q` 或左方向鍵離開。

## 公告依據

官方原始碼為 [ptt/pttbbs](https://github.com/ptt/pttbbs)，網頁版終端為 [ptt/ptt-term](https://github.com/ptt/ptt-term)。倉庫版本不一定等於站台部署版本，引用時請記錄 commit。

| 公告 | 備註 |
| --- | --- |
| [ECMA-48／CSI](https://www.ptt.cc/bbs/PttCurrent/M.1789835163.A.633.html) | |
| [DEC2026](https://www.ptt.cc/bbs/PttCurrent/M.1789835193.A.E46.html) | |
| [SGR Mouse](https://www.ptt.cc/bbs/PttCurrent/M.1789835206.A.7DE.html) | 暫緩 |
| [SGR 66 一字雙色](https://www.ptt.cc/bbs/PttCurrent/M.1789835221.A.6AC.html) | 公告時程：2026-12-01 前停收切斷 Big5 字元的舊式輸入；2026-12-31 前關閉編輯器 Raw mode |
| [Cursor Position Report](https://www.ptt.cc/bbs/PttCurrent/M.1789836427.A.6B9.html) | |
| [標題列與主選單底列](https://www.ptt.cc/bbs/PttCurrent/M.1789902495.A.1C6.html) | |
| [動態指令列與看板資訊](https://www.ptt.cc/bbs/PttCurrent/M.1789918206.A.BF3.html) | |
| [Keep-Alive](https://www.ptt.cc/bbs/PttCurrent/M.1790178013.A.9FB.html) | |
| [DECAWM 自動折行](https://www.ptt.cc/bbs/PttCurrent/M.1790662175.A.563.html) | |
| [DECSTBM 捲動範圍](https://www.ptt.cc/bbs/PttCurrent/M.1790697156.A.14E.html) | |
| [OSC 8 超連結](https://www.ptt.cc/bbs/PttCurrent/M.1790734943.A.8D4.html) | |
| [VCOL 動態分欄](https://www.ptt.cc/bbs/PttCurrent/M.1790827526.A.744.html) | 後續小幅對齊調整不再逐次公告 |
| [帳號用語統一](https://www.ptt.cc/bbs/PttCurrent/M.1797694149.A.365.html) | PTT1、PTT2 皆於 2026-12-20 上線 |
