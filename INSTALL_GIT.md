# Git 安装指南

Git 未安装，需要手动安装。

## 方式一：使用官方安装程序（推荐）

1. **下载 Git for Windows**
   - 访问：https://git-scm.com/download/win
   - 或直接下载：https://github.com/git-for-windows/git/releases/download/v2.43.0.windows.1/Git-2.43.0-64-bit.exe

2. **运行安装程序**
   - 双击下载的 `.exe` 文件
   - 使用默认设置，一直点击 "Next"
   - 重要选项保持默认即可

3. **验证安装**
   ```powershell
   # 关闭并重新打开 PowerShell
   git --version
   ```

## 方式二：使用便携版（快速）

如果只是临时使用，可以下载便携版：

```powershell
# 下载便携版 Git
$ProgressPreference = 'SilentlyContinue'
Invoke-WebRequest -Uri "https://github.com/git-for-windows/git/releases/download/v2.43.0.windows.1/PortableGit-2.43.0-64-bit.7z.exe" -OutFile "PortableGit.7z.exe"

# 解压到当前目录
.\PortableGit.7z.exe -o".\PortableGit" -y

# 添加到 PATH（临时）
$env:Path += ";$PWD\PortableGit\bin"

# 验证
git --version
```

## 安装完成后

继续执行 MANUAL_GUIDE.md 的第一步：推送代码到 GitHub

```powershell
git init
git add .
git commit -m "Initial commit: Knative CI/CD project"
git remote add origin git@github.com:xiejiajia01/knative-test.git
git branch -M main
git push -u origin main
```

---

**推荐使用方式一（官方安装程序），更稳定且包含所有功能。**
