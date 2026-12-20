# 待辦事項

最後更新：2026-12-20。記錄尚未排定時間的工作；完成後移除該項。
PTT 畫面、協定與編碼相關的待辦見[相容性清單](PTT-Compatibility-Checklist.md#待辦與暫緩)，不在此重複。

## 發布

### 製作安裝包

沿用 NSIS 與現有的 `Installer.nsi`，手動步驟見 [Release_procedure.txt](../Release_procedure.txt)。

- [ ] 安裝 NSIS，確認 `Installer.nsi` 可以編譯。
- [ ] 新增 `Package_Installer.bat`：從 git 取出已提交的檔案，準備 `vc_redist.x86.exe`，再編譯安裝檔。目前 `Installer.nsi` 直接取用工作目錄，改過的 `Config.ini`、`FUS` 與圖示會被包進去。
- [ ] 安裝檔改用可與主程式區分的名稱，例如 `PCMan.<版本日期>.Setup.exe`；目前兩者都叫 `PCMan.exe`。
- [ ] 人工測試全新安裝、從舊版升級與解除安裝。

### GitHub Actions 自動發布

- [ ] 推送版本 tag 時，以 `Package_Release.bat` 的流程建置並發布 zip。安裝包完成後再一併加入。

## 程式

- [ ] 熱鍵欄位受輸入法干擾：輸入法開啟時，按住 Ctrl 再按 Shift，Ctrl 偶爾會被清除。推測是 `Lite/HotkeyEdit.cpp` 把 `VK_PROCESSKEY` 當成主鍵，尚未重現；可考慮忽略該按鍵，或停用此欄位的輸入法。
- [ ] 推文按鍵不受大小寫與輸入法影響：只在瀏覽文章畫面，將 Shift+X、Shift+5 固定送出 `X`、`%`，並提供開關。目前以常用字串的熱鍵替代。

## 維護

- [ ] 評估將本機設定檔與 PTT 公告文字檔加入 `.gitignore`，避免一直出現在 `git status` 或被誤提交。
