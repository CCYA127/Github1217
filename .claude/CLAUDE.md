# 扩展记忆占位

参见根目录 `../CLAUDE.md` 与 `../AGENTS.md` 获取完整项目记忆。
此文件可用于存放项目特定的补充上下文（如：当前学习进度、常用命令别名等）。

## 产物交付流程：审查 → 提交 → 推送

> 项目级通用流程。**所有生成产物（代码、文档等）在交付前必须经过此流程。**

**触发命令**：`rongchuang-review-commit-push`（斜杠命令 `/rongchuang-review-commit-push`，定义见 `.claude/commands/rongchuang-review-commit-push.md`）

**执行步骤**：

1. **确定产物**：当前 git 工作区的全部变更（含新增、修改、删除及未跟踪文件）。
2. **并行双审查**：同时启动两个子智能体审查，**必须并行、不得串行**：
   - `AI-Review-Agent`（`.claude/agents/AI-Review-Agent.md`）：以客观第三方 AI 视角审查。
   - `My-Review-Agent`（`.claude/agents/My-Review-Agent.md`）：以项目主人（用户本人）视角审查。
3. **汇总**：向用户呈现两个审查的问题清单与「通过 / 需修改」结论。
4. **提交**：仅当两个审查均通过后，向用户索要提交信息（**提交信息由用户指定**），执行 `git add -A` + `git commit`。
5. **推送**：提交成功后立即 `git push github HEAD` 推送到远程 GitHub 仓库。
6. **未通过**：任一审查未通过时，**停止**提交与推送，反馈问题，待修复后重新执行本命令。

**约束**：审查未通过绝不提交、绝不推送；提交信息必须来自用户。
