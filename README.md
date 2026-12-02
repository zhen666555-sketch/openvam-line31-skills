# 运营宝 31 产线 Skills

从已领取任务接续 31 产线的 Query 制作、二创、V2 提审与复审对账。仓库包含操作标准、场景示例、空白表单和本地媒体检查脚本。[Agent Skills 规范](https://agentskills.io/specification)

| 技能 | 适用任务 |
| --- | --- |
| [`$openvam-line31`](skills/openvam-line31/SKILL.md) | 整批开工与接续、Chrome 工位和直连、回执对账、复审与批次复盘 |
| [`$openvam-line31-query`](skills/openvam-line31-query/SKILL.md) | Query 选材与验原片、同题去重、链接提交和解析返工 |
| [`$openvam-line31-edit`](skills/openvam-line31-edit/SKILL.md) | 原片剪辑、同步字幕、无脸封面、成片验收、V2 提审和打回返工 |

## 在 Codex 中使用

1. 从 GitHub 克隆仓库，把 `skills/` 下三个子目录复制到目标项目的 `.agents/skills/`。保留目录名和同级布局，技能之间通过相对路径引用资料。
2. 在目标项目打开新对话，输入 `用 $openvam-line31 整理本批已领取的 31 产线任务`。单独选材或二创时调用表中的对应技能。
3. 线上执行使用本机已登录的 Google Chrome，按技能核对运营宝和实际媒体请求的直连。平台写入按当批任务授权执行。

## 模板与脚本

- [批次台账](skills/openvam-line31/assets/批次台账.md)
- [候选核验单](skills/openvam-line31-query/assets/候选核验单.md)
- [交付验收单](skills/openvam-line31-edit/assets/交付验收单.md)
- [媒体检查说明](skills/openvam-line31-edit/references/editing.md#最终验收)
