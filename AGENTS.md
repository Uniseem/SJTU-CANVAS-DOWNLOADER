# AGENTS.md

## 双远程 / Dual remotes

提交后请同时推送到 GitHub 与 GitLab：

| Remote | URL |
|---|---|
| `origin` (GitHub) | `https://github.com/Uniseem/SJTU-CANVAS-DOWNLOADER.git` |
| `gitlab` | `https://gitlab.anylocate.cc/anylocate/SJTU-CANVAS-DOWNLOADER.git` |

```bash
git push origin HEAD && git push gitlab HEAD
```

## Fleet / 基础设施

SSH、Mesh、Runner、机器清单等规则在 **Uniseem/machine-management**（GitLab: `anylocate/machine-management`）。做 infra 相关工作前先读该仓的 `README.md` / `AGENTS.md` / `CLAUDE.md`。

## CI

仓库清单见 machine-management 的 `服务/gitlab/镜像清单.md`。

## Uniseem 发版约定

- **macOS** 在维护者自己的 Mac 上本地构建、打包，按需在本机签名和公证。macOS 发版全程不走 CI/CD。
- **其他平台** 由[自建 GitLab 项目](https://gitlab.anylocate.cc/anylocate/SJTU-CANVAS-DOWNLOADER) 的 GitLab CI/CD 构建并打包。发版前核对流水线和标签触发条件，避免旧工作流重复构建。
- **GitHub Releases** 只分发成品。从 GitLab 下载对应版本的发布产物，连同本地生成的 macOS 包，核对提交、版本和架构后原样上传。不要在 GitHub Actions 上重新构建或重新打包。
