PCMan
---
這是 PCMan BBS 用戶端的程式碼。PCMan Combo 已停止維護並自主要開發分支移除；
最後版本封存於 Git tag `combo-final`。

除 Lite 目錄下的 Rijndael.cpp 和 Rijndael.h 為 George Anescu 撰寫，
不是使用 GPL 授權以外，其餘程式碼皆是使用 GPL 授權。

因為授權問題，本專案無法包含舊版 PCMan 的圖示，`Lite\Data\Defaults\Config` 內的是替代圖示。
若要在自己的電腦使用舊版圖示，可從舊版 PCMan 的 zip 檔取出各 bmp 圖檔，或下載 [NonFree.zip](https://github.com/pcman-bbs/pcman-windows/releases/download/9.4.2/NonFree.zip)，
將其中 `NonFree\Lite` 的檔案複製到 `Lite\Debug\PCMan\Config` 與 `Lite\Release\PCMan\Config`。
這兩個資料夾不納入版控；請勿將舊版圖示放進 `Lite\Data` 或提交。

首次釋出時間 2007.01.01

更新免安裝版
---

1. 關閉所有 PCMan。
2. 將新版 zip 解壓縮到原本的 PCMan 資料夾，並選擇取代檔案。

設定、我的最愛、常用字串、站台清單、鍵盤對應與特殊符號都會保留。請不要先刪除舊資料夾。
新版的預設內容不會套用到已有的檔案，需要時可從 `Defaults` 資料夾複製。

使用 Visual Studio 2026 建置
---

1. 安裝 Visual Studio 2026 (Community 版即可)。專案使用 v143 工具集，
   因此也可以使用 Visual Studio 2022 17.14。
2. 開啟 `PCMan.sln`。若缺少元件，Visual Studio 會依 [.vsconfig](.vsconfig)
   在方案總管提示安裝。也可以在 Visual Studio Installer 選擇「匯入設定」並指定此檔案。
3. 選擇 `Debug|Win32` 或 `Release|Win32` 後建置。專案只有 32 位元 (Win32) 組態。

首次建置時，vcpkg 會自動下載及編譯相依套件，需要能連線到 GitHub，
並比平常多花一些時間。套件版本固定在 `vcpkg.json`。

隨程式發布的字碼表、changelog 與預設設定放在 `Lite\Data`，建置時會複製到
`Lite\Debug\PCMan` 或 `Lite\Release\PCMan`。使用者或程式會改寫的檔案 (`Config`、`Keyboard`、
`BBSList`、`Symbols.txt`) 放在 `Lite\Data\Defaults`，PCMan 啟動時只複製不存在的檔案；
要恢復預設值，請關閉 PCMan、刪除該檔案後重新啟動。

手動安裝時，請選擇「使用 C++ 的桌面開發」工作負載，並在「個別元件」確認下列項目。
「最新」版的 MSVC 與 MFC 不能取代 v143 的版本：

| 元件 | 英文名稱 |
| --- | --- |
| MSVC v143 - VS 2022 C++ x64/x86 組建工具 (v14.44-17.14) | MSVC v143 - VS 2022 C++ x64/x86 build tools (v14.44-17.14) |
| 適用於 v143 組建工具的 C++ v14.44 (17.14) MFC (x86 和 x64) | C++ v14.44 (17.14) MFC for v143 build tools (x86 & x64) |
| Windows 11 SDK (10.0.26100) | Windows 11 SDK (10.0.26100) |
| vcpkg 套件管理員 | vcpkg package manager |

也可以在 Developer PowerShell for Visual Studio 中執行：

```powershell
msbuild PCMan.sln /m /t:Rebuild /p:Configuration=Release /p:Platform=Win32
```

WebSocket 連線使用 Windows 內建的 WinHTTP，不需要額外部署 WebSocket、OpenSSL
或其他 TLS 程式庫；WSS 連線需要 Windows 8 以上。快捷鍵 JSON 讀寫使用
`nlohmann/json`，由 vcpkg manifest 自動還原。

常見建置錯誤
---

| 訊息 | 原因與處理 |
| --- | --- |
| `MSB8020` 找不到建置工具 (v143) | 未安裝 MSVC v143 組建工具。不要改用「重定目標方案」升級工具集 |
| `MSB8041` 需要 MFC 程式庫 | 未安裝 v143 的 MFC。只安裝「最新」版 MFC 仍會出現此錯誤 |
| `PCMAN001` 找不到 vcpkg | 未安裝 vcpkg 套件管理員 |
| vcpkg 下載失敗 | 無法連線到 GitHub。請檢查網路、Proxy 或防火牆後重新建置 |

執行需求
---

執行 PCMan 需要
[Microsoft Visual C++ 2015-2022 Redistributable (x86)](https://go.microsoft.com/fwlink/?LinkId=746571)。

打包與發布
---

執行 `Package_Release.bat` 會建置 Release 版並產生 `dist\PCMan.<版本日期>.zip`。
完整發布步驟見 [Release_procedure.txt](Release_procedure.txt)。

GitHub Actions 會在下列時機自動執行，設定檔為 [build.yml](.github/workflows/build.yml)：

| 時機 | 結果 |
| --- | --- |
| 對 `master` 發 Pull Request，或在 Actions 頁面手動執行 | 建置、測試並打包；zip 可從該次執行頁面的 Artifacts 下載 |
| 推送版本 tag，例如 `20261206` | 另外建立附有 zip 的 Release 草稿，確認後再手動發布 |
