# 跨模型审阅（Codex Tribunal）

> 本文档涵盖两种审阅模式：跨模型（Codex）和 Claude 审阅。两者共享相同的核实步骤、门机制和「只审一轮」的规矩。

单模型代码审阅有盲区。模型审阅自己的输出时，往往和写代码时共享相同的假设。跨模型审阅通过让 Codex 独立审阅 diff、Claude 对照源码验证每条发现来解决这个问题。两个模型各自捕获对方遗漏的问题，比任何单一模型都能产生更高置信度的结果。

## Tribunal 流程

跨模型审阅（`/qq:codex-code-review`）每块活只审一轮：

1. Claude 通过 `code-review.sh` 将 diff 发送给 Codex CLI 审阅
2. Codex 返回按严重程度分类的发现（Critical、Moderate、Suggestion）；Critical 只留给红线（见下面「严重级别」）
3. 审阅门激活——Edit 和 Write 操作被阻止
4. Claude 派子 agent 对照实际源码验证每条发现（默认一个子 agent 核整轮，发现太多时分几组并行）
5. 每个子 agent 执行过度设计检查：提议的修复是否与问题成比例？
6. 所有验证子 agent 完成后门解锁
7. 确认的关键问题被修复；过度设计的建议获得更简单的替代方案
8. 红线问题修完靠真跑来证明，不再交一轮审查：一条先在修之前的代码上红、修完转绿的测试，加上把修过的路径真跑一遍
9. 只有存档或持久化格式、付款、会丢失或写坏用户数据的代码这三类，修完让审查人只看修的那几处一次：同一个脚本只给修过的文件，只问每处修对没有。不提新问题，也不算新一轮

```mermaid
flowchart TD
    A["Codex 审阅 diff"] --> B["Claude 验证每条发现"]
    B --> C{"确认？"}
    C -->|否| D["丢弃"]
    C -->|是| E{"过度设计？"}
    E -->|是| F["更简单的修复"]
    E -->|否| G["应用修复"]
    F --> P["红线修复：测试先红后绿，再真跑一遍"]
    G --> P
    P --> R{"存档格式、付款、会丢用户数据？"}
    R -->|是| K["审查人只看修的那几处一次"]
    R -->|否| I["完成"]
    K --> I
    D --> I
```

## 审阅门机制

审阅门是一个机械约束，在发现未经验证时阻止代码编辑。

- **门文件：** `$QQ_TEMP_DIR/review-gate-<session_id>`
- **格式：** `<ts>:<completed>:<expected>` — 时间戳、已完成验证子 agent 数、预期总数
- **激活：** `code-review.sh`、`claude-review.sh`、`plan-review.sh`、`claude-plan-review.sh` 真跑完一次审阅时自己立门；PostToolUse(Bash) hook 只负责宣告
- **效果：** PreToolUse hook 阻止对项目里 `.cs` 文件和项目根下 `Docs/` 里 `.md` 文件的 Edit 和 Write 操作；项目外的文件不拦
- **释放：** 所有验证子 agent 完成后门解锁（`completed >= expected`），由 PostToolUse Agent hook 追踪
- **Stop hook：** `review-gate.sh stop` 在验证未完成时拦一次收尾；门跨轮留着，直到核实做完、技能收尾清门，或者立门 2 小时后过期
- **隔离：** 每个会话按自己的 Claude Code 会话 id 划定门文件范围，并发会话互不干扰

这一轮审阅结束时门自动清理。

## 严重级别

所有审阅命令——无论跨模型还是 Claude 单模型——都将发现分为三个层级：

| 级别 | 含义 | 处理方式 |
|------|------|---------|
| Critical | 红线：崩溃卡死、丢失或写坏存档等持久化数据、核心功能用不了、和用户定了的做反 | 修；修完靠测试（修之前红、修完绿）加真跑一遍证明 |
| Moderate | 红线以下的真问题：逻辑、性能、错误处理、架构 | 酌情修 |
| Suggestion | 风格、命名、小整理 | 报告，通常不处理 |

没有哪条发现会再引出一轮审阅；唯一的例外是上面那一次修复核对，只给最要命的那几类。

有几项检查每次都会附上，用自定义提示替换审阅标准时也不会丢：

- **计划 / 设计审阅——出处：** 保护、为拦某种玩法额外加的限制、砍范围，都要有用户本人的话（[`shared/user-decisions.md`](../../shared/user-decisions.md)）。没有的合成一条 Critical 报出；修法是引用用户原话，或把它挪进 `## Needs the user's decision` 清单（标题保持英文原文）。
- **代码审阅——测试质量：** 检查新增或改动的测试能不能变红、预期值是不是独立于被测代码。
- **代码审阅——`--spec <路径>`（可选，可重复）：** 另外对照设计文档和计划检查代码：漏做、做歪、没要求却做了、需实机确认。这些条目标 `[Spec]`，与严重级别分开列。核实过的同样会处理（漏做的补上或在交接里列出，没要求的保护交用户拍板）；为它们写的代码照修复一样靠测试和真跑证明，大到证明不了的算下一块，在它自己那一轮审。

## Claude 审阅替代方案

`/qq:claude-code-review` 使用 `claude-review.sh` 提供相同的一轮审阅，该脚本调用 `claude -p` 作为进程隔离的审阅者。这与 Codex 路径在架构上是对称的：由独立进程执行初始审阅，然后验证子 agent 对照实际源码检查每条发现。验证步骤在结构上完全相同——并行子 agent 执行相同的过度设计检查——但因为审阅者和验证者属于同一模型家族，跨模型盲区互补的优势有所减弱。只审一轮的结构、审阅门、红线口径和修复的证明方式完全共享。

## 计划审阅

跨模型模式不仅限于代码。`/qq:codex-plan-review` 和 `/qq:claude-plan-review` 对设计文档和实现计划（而非代码 diff）应用相同的「审阅、验证、修复」一轮。这能在问题进入实现之前就捕获架构层面的问题。

## 前置条件

- **Codex 审阅**（`/qq:codex-code-review`、`/qq:codex-plan-review`）：需要 Codex CLI（`npm install -g @openai/codex`）。没装、或 Codex 报额度用完时，可以照 `review.fallback` 换到 Neon、再到 Claude（[审查换人](configuration.md#审查换人)）；跑 Neon 的命令 `review.neon_command` 只从用户级配置或 `QQ_REVIEW_NEON_COMMAND` 读，从不读项目里的文件；报告按实际答上的审查人命名
- **Claude 审阅**（`/qq:claude-code-review`、`/qq:claude-plan-review`）：需要 Claude CLI（`claude`）；`review.claude_model` / `review.claude_effort` 设它的 `--model` / `--effort`
- **MCP 一次性审阅**：`qq_code_review` 和 `qq_plan_review` MCP 工具可供非 Claude 宿主使用（一次性执行，不含核实步骤）；`reviewer` 取 `claude`、`codex`（同样会换人）或 `neon`，结果里的 `reviewer` 是实际答上的那一位

## 相关文档

- [Hook 系统](hooks.md) — 审阅门 hook（PreToolUse、PostToolUse、Stop）
- [架构总览](../dev/architecture/overview.md) — 审阅在插件层级中的位置
- [配置参考](configuration.md) — `policy_profile` 控制审阅强度
