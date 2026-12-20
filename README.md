# 个人编程经验

## 换电脑

1. 安装 Codex，将整个经验目录复制到可信的本地固定位置。无需 Python、Git 或额外模块。
2. 双击「安装.bat」，看到 Install OK 后重新打开 Codex 会话。
3. 请 Codex 读取个人经验索引，核对当前机器的路径。

## 日常使用

- 经验文档直接读取。同步模板后双击「更新.bat」。旧版 Python 安装也可直接更新。
- 移动目录前双击「卸载.bat」，移动后重新安装。卸载保留经验库和其他个人设置。
- 本机安装目标为 CODEX_HOME 或用户目录下的 .codex。personal-learning.json 保存管理区块和权限增量。请勿复制这些本机文件到仓库。
- 已有同名技能、管理区块被手动修改或不支持的 TOML 结构可能导致操作中止。请先检查冲突并备份，避免覆盖个人设置。
- 脚本使用 Windows PowerShell 5.1，仅对子进程指定 RemoteSigned。组织策略或下载文件标记可能阻止运行。脚本不联网、不执行 Git 操作。实际写入权限取决于 Codex 客户端策略。

## 验证

在仓库根目录运行 powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File Scripts/Test.ps1。测试使用临时配置目录，覆盖重复安装、更新、冲突保护及卸载恢复。
