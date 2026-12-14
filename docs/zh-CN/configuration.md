# 配置参考

配置优先级：内置默认值 → profile 继承 → `qq.yaml` → `.qq/local.yaml`。

| 文件 | 提交到仓库 | 用途 |
|---|---|---|
| `qq.yaml` | 是 | 项目级：默认 profile、规则、安装宿主 |
| `.qq/local.yaml` | 否 | 每个 worktree 覆盖：工作模式、profile、信任等级、工作流 |
| `~/.config/qq/local.yaml` | 否（每台机器一份） | 用户级配置：`review` 段（[审查换人](#审查换人)），这台机器上的所有项目都读；`QQ_USER_CONFIG` 可以指到别处 |
| `CLAUDE.md` / `AGENTS.md` | 是 | 编码规范、架构规则 |
| `.qq/state/session-decisions.json` | 否（自动生成） | 跨 skill 决策日志——`/qq:go` 会读它，让同一个 session 里后面的 skill 跟前面的决策保持一致 |

## qq.yaml 参考

### 顶级字段

| 字段 | 类型 | 默认值 | 描述 |
|---|---|---|---|
| `version` | int | `1` | 配置 schema 版本 |
| `default_profile` | string | `feature` | 未设置本地覆盖时使用的 profile |
| `work_mode` | string | (profile) | `prototype` / `feature` / `fix` / `hardening`（别名：`release`） |
| `policy_profile` | string | (profile) | `core` / `feature` / `hardening` |
| `trust_level` | string | `trusted` | `trusted` / `balanced` / `strict` |
| `workflow` | string | `heavy-review` | `heavy-review`（重审核）/ `prototype-loop`（原型 loop） |
| `enabled_rules` | list | (引擎) | 要执行的策略规则（替换 profile 默认值） |
| `task_focus` | any | null | `/qq:go` 的任务焦点提示 |
| `engine` | string | (自动检测) | 游戏引擎 id |
| `review` | mapping | （无） | Codex 审不了时换谁审：[审查换人](#审查换人) |

### install

| 字段 | 类型 | 默认值 | 描述 |
|---|---|---|---|
| `hosts` | list | `[claude, codex, mcp]` | 接收托管配置的宿主环境 |
| `add_modules` | list | `[]` | 额外安装的模块 |
| `remove_modules` | list | `[]` | 排除的模块 |
| `sync` | bool | `false` | 安装时清理过期的托管文件 |

### profiles

在 `profiles:` 下定义自定义 profile，通过 `extends` 继承内置 profile。每个 profile 可设置 `work_mode`、`policy_profile`、`trust_level`、`workflow`、`packs`（替换）或 `add_packs`/`remove_packs`（增量）、`enabled_rules`（替换）或 `add_rules`/`remove_rules`（增量），以及 `skills`/`hooks` 开关（`{enable: [], disable: []}`）。

自定义 profile 要起新名字。和内置同名的（比如 `feature:`）会整份顶替内置的那个，而不是在它上面改，没列出来的 pack 连同钩子都会丢；写成 `feature: {extends: feature}` 又是循环继承。用 `my-feature: {extends: feature}`，再把 `default_profile` 指向它。

## 内置 Profile

每个 profile 继承自上一个。

| Profile | 继承自 | 工作模式 | 策略 | 新增 Pack |
|---|---|---|---|---|
| `lightweight` | -- | `prototype` | `core` | runtime-core, workflow-basic, workflow-utility, hooks-auto-compile |
| `core` | lightweight | `feature` | `core` | -- |
| `feature` | core | `feature` | `feature` | workflow-planning, workflow-review, hooks-review-gate, git-pre-push |
| `hardening` | feature | `hardening` | `hardening` | workflow-docs, hooks-skill-review |

## 工作模式 vs 策略 Profile vs 信任等级 vs 工作流

四个独立旋钮，任意组合都有效——`prototype` 工作模式可以搭配 `hardening` 策略。

**工作模式（Work Mode）**——"这是什么类型的任务？"控制期望产出哪些 artifact。

| 模式 | 设计文档 | 计划 | 审阅 | 测试 |
|---|---|---|---|---|
| `prototype` | 否 | 否 | 否 | 定向/手动 |
| `feature` | 是 | 是 | 是 | 定向 |
| `fix` | 否 | 否 | 否 | 回归 |
| `hardening` | 否 | 否 | 是 | 完整/定向 |

**策略 Profile（Policy Profile）**——"需要多少验证？"设定验证下限。

| 策略 | 编译 | 测试 | 策略检查 | 审阅 | 文档漂移 |
|---|---|---|---|---|---|
| `core` | 必须 | 基础 | 建议性 | 关闭 | 关闭 |
| `feature` | 必须 | 定向 | 预期 | 轻度 | 建议性 |
| `hardening` | 必须 | 强力 | 必须 | 必须 | 必须 |

策略 `feature`/`hardening` 自动添加 `workflow-review` + `hooks-review-gate`；`hardening` 还添加 `workflow-docs`。

**信任等级（Trust Level）**——"自动授权多宽？"

| 等级 | Worktree 访问 | 原始引擎命令 |
|---|---|---|
| `trusted` | 自动 | 可见 |
| `balanced` | 仅 closeout | 隐藏 |
| `strict` | 需显式启用 | 隐藏 |

**工作流（Workflow）**——"流程走多重？"改的是设计、计划、审查、执行这几个技能怎么跑，不改任务要产出哪些 artifact。

| 环节 | `heavy-review`（重审核，默认） | `prototype-loop`（原型 loop） |
|---|---|---|
| 设计 | 完整设计文档，再跑一次 post-design-review | 先轻查一轮业界公开做法（演讲、工程文章、官方文档；参考游戏只在有类似功能时看），写进 References 一节，再写一份编号验收清单（一句带数字的成果；拿到什么、在哪看得到、不做什么、怎么算做完）。用户点头才往下走：这是唯一的硬停点，`--auto` 从点头之后才开始 |
| 计划 | 完整实现计划 | 切片清单：每片写覆盖哪几条验收项、先写哪个检查、动哪些文件 |
| 计划审查 | 每份计划都审，审一轮 | 只在难撤回时审一轮（存档或持久化格式、多线程、跨模块公共接口） |
| 执行 | 每阶段派审查子 agent | 每片先写检查跑出红，再实现到绿；每个检查点重读清单。超过 execute 那条小活线（超过 3 步、超过 3 个文件或要编译）的活，每片开工前还要看正本，交代码审查前把写回清单并回正本 |
| 代码审查 | 只审一轮；每条发现都由子 agent 核实（这一轮的发现可以交给一个子 agent 一起核） | 只审一轮，主 agent 自己核实；收尾由没参与干活的 agent 逐条对清单要证据（超过小活线的还核：新测试抓得住、写回清单并回了、问答记录） |
| 审查门 | 开 | 关，除非 `hooks.enable` 点名 `review_gate` |

规则集中写在 [`shared/prototype-loop.md`](../../shared/prototype-loop.md)，受影响的技能顶部都写明按它哪一节做。别和 `work_mode: prototype` 混了：那个是干脆跳过设计和计划。

两种工作流都是一块活只审一轮。严重只认红线：崩溃卡死、丢失或写坏存档等持久化数据、核心功能用不了、和用户定了的做反。红线问题修完，靠一条先在旧代码上红、修完转绿的测试加上真跑一遍来证明，不再交一轮审查。只有存档或持久化格式、付款、会丢失或写坏用户数据的代码这三类，修完让审查人只看修的那几处一次：不提新问题，也不算新一轮。

`workflow` 的取值顺序同 `trust_level`：`.qq/local.yaml` > `qq.yaml` > profile > 默认。哪一层写了认不出的值就跳过那一层、留下层的；技能参数里的 `--workflow` 比这些都优先。`qq-project-state.py` 和 `qq-config.py field workflow` 会报出它（带 `workflow_source`）。配置每次调用都现读，切换只改 `.qq/local.yaml` 一行，不用重开会话；已经在跑的 `--auto` 流水线沿用开跑时的工作流。

## 本地覆盖

`.qq/local.yaml` 按 worktree 覆盖 `qq.yaml`（已 gitignore）。`qq.yaml` 中的任何字段都可出现；本地值优先。

```yaml
work_mode: prototype
policy_profile: lightweight
profile: core
trust_level: balanced
workflow: prototype-loop
add_packs:
  - workflow-review
skills:
  disable:
    - codex-code-review
```

也可以用行内写法，如 `hooks: {disable: [auto_compile, compile_gate]}`。缩进只能用空格，不能用 Tab。`qq.yaml` 或 `.qq/local.yaml` 解析不了时，`qq-config.py`、`qq-project-state.py` 等入口会非 0 退出，并报出文件、行号和键名。Claude Code 的钩子（`auto_compile`、`compile_gate`、`review_gate`、`skill_review`、`auto_pipeline`）读不出配置时一律按关闭处理，配置写坏不会卡住会话；作为补偿，SessionStart 钩子每次开会话都会把这个错误报出来（修好之前也不做脚本同步）。git 的 `pre-push` 钩子（`git_pre_push`）跑在你的终端里，会打出错误并拒绝这次推送（`git push --no-verify` 可跳过）。手改配置后可以跑一次 `python3 scripts/qq-config.py resolve` 确认。

## 审查换人

`/qq:codex-code-review`、`/qq:codex-plan-review`，以及 `reviewer: codex` 的 MCP 审查工具，在 Codex 审不了时可以换人：没装 Codex CLI，或者 Codex 报额度用完（它 stderr 末尾自己打的那行 `ERROR:` 里有 "usage limit" 和 "try again at"）。Codex 别的报错照旧算审查失败，不换人。没写 `review` 段的，行为不变。

```yaml
review:
  fallback: [neon, claude]   # Codex 之后依次试；[] 或 none 表示不换人
  neon_command: python3 /path/to/review_with_neon.py --prompt-file   # 只认用户级配置（见下）
  claude_model: opus         # claude -p --model（不写就用 CLI 的默认）
  claude_effort: xhigh       # claude -p --effort（不写就用 CLI 的默认）
```

| 键 | 环境变量 | 含义 |
|---|---|---|
| `fallback` | `QQ_REVIEW_FALLBACK`（如 `neon,claude`） | Codex 之后依次试的审查人：`neon`、`claude`。这台机器上没配好的（没有 `neon_command`、没装 `claude`）跳过。 |
| `neon_command` | `QQ_REVIEW_NEON_COMMAND` | 审一份提示词文件的一条命令加参数；只从用户级配置和这个环境变量读。qq 照 POSIX shell 拆词的规矩把它拆成参数（引号、反斜杠转义、词首的 `#` 起是注释；引号外词首的 `~` 是家目录；Windows 上路径用正斜杠或单引号），不经 shell、在项目根目录下直接执行，把提示词文件的路径追加成最后一个参数。shell 在拆词之外还会做的那些都不支持，这样写的会被忽略并给一条警告：引号外的管道、重定向、`;`、`&`、`(` `)`、反引号，通配符（`*`、`?`、`[`），`$` 展开（`$变量`、`${变量}`、`$(…)`，双引号里的也算），命令前的 `NAME=值`。用单引号括起来或者转义过的，就是普通参数。它把审查结论打到标准输出、退 0。退 2 表示用不上，退 1 表示没跑成；任何非 0 退出或者没有输出，都换下一位。 |
| `claude_model` | `QQ_REVIEW_CLAUDE_MODEL` | 所有 Claude 审查的 `--model`：换人换到的，和 `/qq:claude-code-review`、`/qq:claude-plan-review`。 |
| `claude_effort` | `QQ_REVIEW_CLAUDE_EFFORT` | 所有 Claude 审查的 `--effort`。 |

分层，后面的覆盖前面的：`qq.yaml` → 用户级配置（`~/.config/qq/local.yaml`，或 `QQ_USER_CONFIG` 指的文件；一台机器一份，所有项目和工作区都读）→ `QQ_REVIEW_*` → `.qq/local.yaml`。`neon_command` 例外：它是会被执行的命令，而项目里的文件说不清是谁放的（提交、子模块、压缩包、符号链接），所以只从用户级配置和 `QQ_REVIEW_NEON_COMMAND` 读；写在 `qq.yaml` 或 `.qq/local.yaml` 里的会被忽略，并给一条指到用户级配置的警告。`review` 段里的问题（认不出的审查人、读不了的用户级配置）只出警告、不报错，因为装着不同版本 qq 的项目读的是同一份用户级配置。用户级配置只读 `review` 段。`python3 scripts/qq-config.py review` 打出审查会用的设置，一行一个 `key=值`（值里的控制字符都转义，任何值都多拆不出一行；会被执行的值，也就是 `neon_command` 拆出的参数、`claude_model`、`claude_effort`，带任何控制字符就不认，用户级配置的路径带换行时 `neon_command` 也不认），`qq-config.py field review` 还带每个键来自哪一层。项目的 `qq.yaml` 或 `.qq/local.yaml` 解析不了时，审查脚本只在可能配了换人时才说一句（用户级配置文件在、设了 `QQ_REVIEW_*`、或者那份坏文件里有 `review` 键），不然输出照旧。

报告按实际答上的审查人命名——`Docs/qq/<分支>/neon-code-review_<时刻>.md` 或 `claude-code-review_<时刻>.md`，`<文档>_neon_review.md` 或 `<文档>_claude_review.md`——第一行是 `> Reviewer: …`，写明前面几位为什么没审成；没答上的审查人不留报告。没换过人时（Codex 因为别的原因失败，或者什么都没配），审查失败照旧留下报告，有多少输出留多少，没有就是空的。`plan-review.sh --which` 按顺序打出计划审查会试的审查人；`/qq:plan` 照它推荐：打出任何一位就推荐 `/qq:codex-plan-review`，什么都没打出就推荐 `/qq:claude-plan-review`。

## 安装选项

`install.sh` 读取 `qq.yaml`，同时接受 CLI 参数：

| 参数 | 描述 |
|---|---|
| `--profile <name>` | 起始 profile：`lightweight`、`core`、`feature`、`hardening` |
| `--modules <list>` | 逗号分隔的模块列表 |
| `--without <list>` | 逗号分隔的排除模块 |
| `--preset <name>` | 一键预设：`quickstart`、`daily`、`stabilize` |
| `--wizard` | 交互式安装（与 `--preset` 互斥） |
| `--sync` | 清理不在当前 profile 中的过期托管文件 |

## 相关文档

- [qq.yaml 模板](../../templates/qq.yaml.example)
- [CLAUDE.md 模板](../../templates/CLAUDE.md.example)
- [AGENTS.md 模板](../../templates/AGENTS.md.example)
- [项目状态 Schema](../dev/qq-project-state.md)
