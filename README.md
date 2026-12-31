# 橘港快邮 / Citrus Quay

B2 · 06041 · Godot 跑酷竞速 · 中等

**一分钟试玩**　使用 Godot 4.5.1 Standard 打开 reference/project.godot 并按 F5。标题按 V 看一条按键示范。Q 回港，1 单练第一段，Enter 正式跑。邮差会自己滚动。角色脚下碰到青色上箭头时点空格跳过木箱或海口，黑色下箭头处开始按住下，穿过邮闸松手。红箭头可选。收齐连续三枚邮戳会自动顺风。末班船 75 秒后出发。

**分发**　这是独立的一题。给答题方 brief/、materials/ 和 starter/。其中 starter 是单独能运行的按键显示器，动作和路线逻辑待完成。materials/ 提供规则、路线、可用图集和源绘图页。将 reference/、tests/、proof/ 留给验收方。两份工程各自可单独移走，重复的原图为离线独立运行所需。来源和使用授权见 RIGHTS.txt。

## 复现

实测 Ubuntu 22.04.5 LTS x86_64，Godot 4.5.1.stable.official.f62fdbde1 标准版，GL Compatibility，Mesa 23.2.1 llvmpipe，系统装有 Noto Sans CJK SC 及 DejaVu Sans。实际开窗检查 1280×720 和 960×540。中文桌面也可用微软雅黑或苹方，不依赖额外插件。其他系统和显卡未作等同承诺。先解压到可写位置。第一次导入如有纹理扫描，请等待完成。Godot 编辑器可直接分别导入两个 project.godot，也可用命令行。以下命令以题包根目录为当前目录，godot 代指引擎可执行文件。交互运行的两个窗口分别退出后再执行下一条。

```
godot --version
godot --path starter
godot --path reference
godot --headless --path starter --script res://input_test.gd
godot --headless --path reference --script res://checks.gd
godot --headless --fixed-fps 60 --path reference --script res://keyboard.gd
python3 tests/verify_run.py
```

- 第四行向起始工程发出键盘事件。第五行覆盖 75 个判据，末行 RESULT 75 pass / 0 fail。第六行在正常物理处理流程中注入按键，含第 475 步暂停与外部输入干扰的回放，末行 MATCH true。测试不覆盖用户默认最佳纪录。
- 最后一行使用独立 Python 3.10+ 标准库程序按解析抛物线复算全戳按键，不调用引擎。无 Python 也能玩及运行引擎测试。proof/ 下有 16 张实机画面、对应命令的输出及改版记录。tests/rubric.md 说明如何独立试玩、打分。
- 要重取图片，在有图形桌面时执行 godot --path reference --fixed-fps 60 --script res://screens.gd，画面写入该项目的 user://screens 目录。命令会在运行中缩小窗口一次。若同名文件已存在会更新。无图形桌面只跑无头命令即可。
- SHA256SUMS.txt 记录交付文件的校验值。建议解压后在打开编辑器前先运行 sha256sum -c SHA256SUMS.txt 复核。编辑器创建的 .godot 缓存无需分发。

## 操作和本机数据

|键|作用|
|---|---|
|Enter / 1、2、3|正式 / 分段练习|
|H / Esc|手册 / 返回。比赛中 Esc 切换暂停|
|V|标题看示范，结算重放刚才的记录|
|空格、W、↑、鼠标左键|跳跃。菜单上的左键用于按按钮|
|S、↓、鼠标右键|保持压扁，长按第 44 步起减速|
|P / R / Q|暂停与恢复 / 重来 / 回港|
|G / M|切换个人影子 / 静音|

每个正式成功局会与本机成绩比较。游戏只在 user://citrus-quay-v1.json 保存最快按键序列、影子开关及声音设置。损坏的成绩会被忽略。示范、练习、未送达或回放不更新最快成绩。没有联网或真实用户信息。参考工程可直接读 PNG，不依赖预先导入的纹理缓存。
