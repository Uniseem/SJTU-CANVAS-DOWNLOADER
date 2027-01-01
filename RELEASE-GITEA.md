# 发版

在[个人 Gitea](https://gitea.anylocate.cc/anylocate/SJTU-CANVAS-DOWNLOADER/actions) 选择 `main`，设置 `release_tag` 为本次版本标签。推送受保护的版本标签也会启动发版。使用同一提交构建。日常推送不发版。

## macOS

在 apps/desktop 执行 npm ci、npm run build:engine、npm run build 和 node scripts/package-mac.mjs --arch arm64 或 --arch x64。检查 ZIP 的目标架构。打包、签名和公证均由维护者在自己的 Mac 上完成。

## 下载和发布

从同一条成功的 Gitea 流水线下载 `windows` 的作业归档。只取各归档中 `release-files/` 目录内的文件，核对版本、提交和架构。加入本机生成的 macOS 成品。将成品原样上传到同一标签的 GitHub Release 草稿，检查校验值后再发布。GitHub Actions 不构建发布包。

## 构建条件

- Windows 需要 Node.js 22、Rust MSVC 和 Visual Studio C++。签名可用受保护的 WINDOWS_CERTIFICATE_PFX 与 WINDOWS_CERTIFICATE_PASSWORD。

使用 Release 工作流。核对归档内的 commit、tag 和 sha256 后解开 bundle.tar.gz，发版产物保留 14 天。仅在明确授权时填写推送开关或手动发布作业名。
