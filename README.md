# 个人编程经验

仅在个人可信设备上使用。需要 Windows、Git、Python 3.11+ 和 PowerShell。
将私有仓库克隆到独立目录，在仓库根目录执行以下命令。

~~~powershell
.\Scripts\Install.ps1
~~~

重新打开 Codex 会话，确认加载 personal-learning 和 INDEX.md。安装目标为 CODEX_HOME，默认是用户目录下的 .codex。脚本合并全局指令，安装技能，并在 sandbox_workspace_write 中添加本仓库。实际授权受客户端策略限制。安装状态 personal-learning.json 只保存在本机。已有同名技能或全局覆盖指令时请先检查冲突。

若 PowerShell 禁止运行脚本，可直接执行 python -X utf8 Scripts/manage.py Install。更新和卸载时将 Install 换成 Update 或 Uninstall。

## 同步与更新

经验文件直接从仓库读取。换电脑前检查 git status，提交经验变更并推送到自己的私有远端。另一台电脑在工作区干净时执行以下命令。

~~~powershell
git pull --ff-only
.\Scripts\Update.ps1
~~~

模板改动请编辑 Codex 目录，避免直接编辑已安装的技能和管理区块。脚本不自动联网、提交或推送。

## 卸载或迁移目录

移动仓库前运行 .\Scripts\Uninstall.ps1。仅撤销安装器管理的内容，保留经验库。若手动改动导致冲突，请先备份并对照本地状态文件检查差异。移动后重新安装。
