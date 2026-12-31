# voice-expense-ledger

## 本地 SDK 配置

本仓库自带一份 Flutter SDK 与 Android SDK，分别放在仓库内的 `.tools\f` 和 `.tools\a`，不依赖其他项目里的 SDK。`.tools/` 与 `android/local.properties` 已被 `.gitignore` 忽略，不随仓库提交。

准备好 `.tools` 目录后，在仓库根目录运行：

```powershell
powershell -ExecutionPolicy Bypass -File tool\setup_local_sdk.ps1
```

脚本会检查 `.tools\f\bin\flutter.bat` 与 `.tools\a` 是否存在，把 `android\local.properties` 中的 `flutter.sdk`、`sdk.dir` 指向本仓库的 `.tools`（保留其它配置项），再在进程内把 `ANDROID_HOME`、`ANDROID_SDK_ROOT` 指向 `.tools\a`，调用该 Flutter SDK 执行 `flutter pub get`。脚本可重复运行。

Flutter 工具链还会读取用户级配置 `%APPDATA%\.flutter_settings` 里的 `android-sdk`，它的优先级高于 `ANDROID_HOME` 和 `ANDROID_SDK_ROOT`，并且与其它项目共用。如果其中仍固定着其它项目的 SDK 路径，请先移除该项。日常 Flutter 命令请使用仓库内的包装脚本，它会在当前进程设置上述两个环境变量并调用 `.tools\f` 中的 Flutter：

```powershell
powershell -ExecutionPolicy Bypass -File tool\flutter.ps1 pub get
powershell -ExecutionPolicy Bypass -File tool\flutter.ps1 build apk --release
```
