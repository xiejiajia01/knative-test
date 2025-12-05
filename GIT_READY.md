# Git 已安装完成！

Git 便携版已安装到项目目录。

## 使用方法

在项目目录下，使用以下方式调用 git：

```powershell
# 方式一：使用完整路径
.\PortableGit\bin\git.exe --version

# 方式二：添加到当前会话的 PATH（推荐）
$env:Path = ".\PortableGit\bin;" + $env:Path
git --version

# 现在可以直接使用 git 命令了
git init
git add .
git commit -m "Initial commit"
# 等等...
```

## 快速开始

1. **添加 Git 到当前 PowerShell 会话：**
   ```powershell
   $env:Path = "$PWD\PortableGit\bin;" + $env:Path
   ```

2. **验证 Git 可用：**
   ```powershell
   git --version
   ```

3. **配置 Git 用户信息（首次使用）：**
   ```powershell
   git config --global user.name "Your Name"
   git config --global user.email "your.email@example.com"
   ```

4. **继续执行 MANUAL_GUIDE.md 第一步**

---

**现在 Git 已准备就绪！** 🎉

继续查看 MANUAL_GUIDE.md 并从第一步开始操作。
