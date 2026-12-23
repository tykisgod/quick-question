# Changelog

All notable changes to quick-question are documented here.

## [1.27.1] — 2026-12-23

The review gate hooks no longer start a script when no gate is open. Every Edit, Write, Bash and Agent call and every turn end used to launch review-gate.sh only to find no gate file and exit; with a few dozen sessions on one machine that added up to several hundred process starts a minute. On macOS and Linux the hook command now checks for this session's gate file itself and starts review-gate.sh only when it exists; Windows still starts it every time. An open gate blocks and records exactly as before; test.sh checks both cases.



## [1.27.0] — 2026-12-14

Reviews run one round per block in both workflows. [Critical] means a red line only: a crash or hang; lost or corrupted saved data, money or items; a core feature that stops working; the opposite of a decision the user made. Everything else is Moderate at most, and the default review prompts say so. A red-line fix is proven by running it, not by another round: a test that fails on the unfixed code and passes after the fix, plus a real run of the fixed path (for what no check can catch, such as how something looks or feels, the real run with a capture). Only fixes in save formats, payments, or code that can lose or corrupt user or player data get one fix check: the reviewer checks just those fixes, raises nothing new, and it does not count as a round. The code review skills record verified only when every red line is fixed and proven, record failed and stop --auto otherwise, and write the record, clear the review gate and its pending marker in one command. post-design-review and design no longer loop until the review comes back clean. shared/large-work.md §Round 2 becomes §Proving a fix. Wording that sends agents round after round (loops until no critical issues remain, max 5 rounds, Round N/5) is gone, and test.sh guards against it coming back.



## [1.26.0] — 2026-12-08

Code review and plan review can now fall back to other reviewers. When Codex is not installed or reports its usage limit, the review moves down a configurable list (review.fallback, e.g. [neon, claude]): a local reviewer command (review.neon_command, read only from the user config ~/.config/qq/local.yaml or QQ_REVIEW_NEON_COMMAND, never from repository files) and then Claude, whose model and effort can be set (review.claude_model, review.claude_effort). Reports are named after the reviewer that actually answered and say who reviewed in their first line. The four review entry points now share one runner (scripts/review.sh); /qq:plan's reviewer recommendation and the MCP review tool follow the same chain. Without review.fallback configured, behavior is unchanged.



## [1.25.0] — 2026-12-03

Shared guides for the work between an approved design and a merge, pointed to from the step that uses them. shared/asking-the-user.md: check what was already said, decide whether to ask, one question per screen with two or three concrete options and a recommendation, numbers, recording answers and leanings, a question log. shared/large-work.md: research in blocks, several agents writing at once (one worktree each, made one at a time, merged only by the main agent) with progress notes, subagent prompt templates, proving new tests catch bugs (red on the old code, the implementation broken on purpose), reviewing a committed snapshot while the working tree still changes, review prompt additions, round 2, splitting one review round, closeout. shared/spec-sync.md: one copy of each fact, which side wins when spec and code disagree, reading the spec before each step, the write-back list, merging back with source marks, checking a merge-back, telling those who build from the spec. skills/record/reference/choice-pages.md: pages where the user picks between visible variants (one question per page, everything else equal, enlarged crops, images first, marks on the image, self-check, re-issuing under a new name). design, plan, execute, both code reviews, record, doc-drift, doc-sync and user-decisions point to them. Under prototype-loop, work above execute's trivially-small line reads the spec before each slice, keeps a write-back list and merges it into the spec before the code review, and the closeout checker also proves the new tests catch bugs and checks the write-back list and the question log. Review rounds, stops and the review gate are unchanged in both workflows, and heavy-review gets no new checks. test.sh guards the guides' sections and pointers with a small CommonMark block reader, its self-test, and mutation and valid-layout cases.



## [1.24.0] — 2026-10-17

/qq:record adapts to the scene: occlusion-aware cameras (ClearEye / Fixed / Follow skip a viewpoint inside or behind buildings and props, subject exempt via self), shots that run until the effect (Min / Max / Done, latched, with a seen flag that --batch names), --batch from/to cuts in game seconds with validation, and a safer ONLY retake guard.



## [1.23.3] — 2026-10-14

qq:record plays real time by default; slow motion is only an extra link. A review page whose only version of a 120 fps capture was the 4x slow-motion encode made a reviewer think the water itself moved that slowly. qq-frames-to-mp4 --batch now puts every clip on the page in real time at its capture rate (thinned to at most 60 fps, captions kept on their original frame numbers) and, for clips captured above --slow-fps (default 30), adds a slow-motion copy <clip>_slow.mp4 with a speed badge that the page links under the clip ("4x slow motion", in the page language). --batch no longer takes --fps. qq-review-page understands the "slow" field and pairs <clip>_slow.mp4 with <clip>.mp4 in --scan; qq-contact-sheet --batch skips the slow copies. SKILL.md adds a Speed column to the shot list (real time; slow motion only next to it) and says to capture at 30 unless an event is too fast to see; the Unity template notes that frame counts scale with FPS.



## [1.23.2] — 2026-10-14

qq:record: a retake can no longer wipe the first take. With ONLY set, the Unity template refuses an output folder that already holds an encoded recording unless its name ends in -retake (an evaluation lost its first take to a mistyped OUT). SKILL.md now says when to simply re-record the whole list (it takes a minute or two) instead of a retake folder, and to read one full-size frame for small effects that 480 px sheet tiles can't show. reference/unity.md covers scenes that pose the camera in their own Update. The template asks for readbacks in the reader's language and one-line captions.



## [1.23.1] — 2026-10-14

qq:record fixes from the second review. Encoding: negative --start-left/--start-right are refused; in a side-by-side, a right-hand video at another frame rate is resampled to the output rate so both halves show the same moment; --captions follow --start-left; a failed clip in --batch cancels the queued ones. Contact sheets: a screenshot set (names that are not a numbered sequence) puts every image on the sheet, one 1440 px column for wide images, labelled with file names. Review page: a missing ffmpeg is reported once; --scan never overwrites an edited review.manifest.json. Broken images and a wrong QQ_FFMPEG name the file instead of raising a traceback. Unity template: the default-camera shot comes first, the camera controller is switched per shot at f == 0, ONLY uses new[] { ... } and rejects unknown names, captions and clips.json share one escaper. SKILL.md no longer hard-codes zh-CN in its commands and notes that side-by-side labels cover captions burned into the bottom of the inputs.



## [1.23.0] — 2026-10-14

New skill /qq:record (28 skills): records review videos and screenshot sets of a running game and turns them into a review page. The steps: a shot list (every visible item gets one clip), pick the capture path, prove the effect actually happens, capture at a locked game-time step, encode, read contact sheets before anyone sees it, build the page, hand off the link plus the local path. Three scripts back it. qq-frames-to-mp4 turns frame directories or existing videos into captioned H.264 / yuv420p / faststart mp4 with even dimensions (never padded to 1088), side by side with labels, a slow-motion badge and --start-left/--start-right alignment; --batch encodes every clip of a recording in parallel and writes a page manifest. qq-contact-sheet tiles evenly spaced frames for the self-check, with layouts for wide side-by-side clips and screenshot sets. qq-review-page builds a self-contained page with relative links from a manifest and refuses missing files. A Unity Editor recorder template runs through eval_file in Play mode with no project changes (locked captureFramerate, RenderTexture capture without overlay UI, stills, per-frame captions, ONLY for retakes); reference notes cover Unity in depth, plus Godot Movie Maker and Unreal. The shared Unity CLI reference gains eval_file, and CI installs Pillow and imageio-ffmpeg so the new self-tests also run on macOS.



## [1.22.0] — 2026-10-13

Fixes from the v1.21.3 audit in issue #6, each verified before it was fixed; in scope: what Unity users (especially on Windows) and qq's own development and release hit (#8 and #15 are not fixed). Review gate: the Stop verdict and the cleanup no longer race. An unverified gate blocks the stop once (stop_hook_active), stays for the next turn, expires after 2 h; session cleanup moved to SessionEnd and no longer overwrites 'verified' with 'cleared'. A review round that passes with nothing left to verify now records 'verified'. Review state is per session: a new session's /qq:go suggests a review again, and MCP or doctor without a session id report 'unknown'. Gate paths are matched against the project root: files outside the project pass, only the root Docs/ is protected, and the comparison is case-sensitive on Linux. install.sh adds .qq/state, .qq/runs and .qq/telemetry to .git/info/exclude. MCP: the server starts on a default install (engine bridges load lazily); qq_compile and qq_run_tests trust the exit code and only records written by this run; review tools now ship with host-mcp and return one layer, with isError on failure; on Windows the bridges run Git Bash instead of the System32 WSL launcher and run .sh through bash, and .mcp.json uses the Python install.sh detected (qq-worktree keeps it). Workflow: hardening reaches commit-push once doc-drift records its run (a --module check does not count, and the record expires when the checked engine code changes); add-tests, best-practice and doc-drift --auto advance the pipeline and start one when run alone. The qq.yaml template no longer carries profiles that shadowed the built-in ones; projects installed from an older template should delete the profiles block from qq.yaml to get compile_gate and auto_pipeline back. Scripts: policy-check works without mapfile and strips CR on Windows; code-review reports go to Docs/qq/<branch>/ with second-precision, collision-safe names; claude review prompts go through stdin and name every --files file; the plan-review fallback skips review reports. Repo: .githooks/pre-push reads the version with Python; the release co-author comes from --co-author or QQ_RELEASE_CO_AUTHOR; the dead codex_auto_resume switch is gone; docs describe the official Unity CLI channel and 27 skills, and tykit-era docs are marked outdated.



## [1.21.3] — 2026-10-12

Prototype Loop no longer skips the look-up: before the checklist, a short look-up of public practice (conference talks, engineering blogs, official docs and courses, papers, open-source projects; reference games only for similar features, as a reference not to copy) goes into a new References section; execute looks things up first when a slice uses an unfamiliar API, builds a well-worn mechanism, or an error survives a round of debugging; closeout checks the References sources.



## [1.21.2] — 2026-10-12

Auto pipeline (--auto) Stop hook now reminds once and only guards its own session: the claude -p started by claude-review.sh (or any other session in the same checkout) is no longer blocked or counted toward the pipeline's circuit breaker, and stop_hook_active is honored (it compared Python's True with "true" and never matched). The pipeline records the session that started or last advanced it.



## [1.21.1] — 2026-10-11

heavy-review: verification may be merged. Rounds and severity rules are unchanged; by default one verifier subagent checks all of a round's findings and gives a verdict for each, splitting into a few parallel groups only when there are too many for one agent. Review-gate notice, the four review skills, the verification prompt and docs updated; the gate already counts N=1.



## [1.21.0] — 2026-10-11

New fourth config axis `workflow`: `heavy-review` (default, unchanged) or `prototype-loop`. Prototype Loop: design writes only what is wanted (user's words, one quantified outcome, numbered acceptance checklist) and waits for the user's approval; plan is a slice list; each slice writes its check first (red), then implements to green, then re-reads the checklist; plans are reviewed only for persistence formats, concurrency or cross-module public interfaces; code review runs one round verified by the main agent, with no per-finding verifier subagents and no review gate; closeout has an uninvolved agent check every checklist item for evidence. Set it per project or per worktree in .qq/local.yaml, or per invocation with --workflow.



## [1.20.0] — 2026-10-06

设计到审查一路补上「出处、对照设计、里程碑、测试质量」，并按 Claude 5 一代官方瘦身原则清理全部 skill。出处：保护、为拦玩法额外加的限制、砍范围三类归用户拍板（shared/user-decisions.md），设计与计划评审永远附带出处检查，没有用户原话的进「## Needs the user's decision」清单、按常规规则先做、不挂着等人。代码审查可选 --spec <设计文档/计划>（可重复）对照设计，报漏做、做歪、没要求却做了、需实机确认，标 [Spec]，与严重级别分开；--auto 续跑代码审查时自动带上设计文档与计划，不收文档的技能续跑不再带路径；审查脚本认 --auto，分支模式会提示未提交与未跟踪文件不在 diff 里。qq:plan 加里程碑（第一个里程碑尽早能玩到核心）与「Not in this plan」，qq:design 加用户原话行与编号验收清单，qq:execute 到里程碑通知用户、收尾带 --spec 审；调研结论标来源；补测试与代码审查加测试质量几问。清理：依据 Anthropic《The new rules of context engineering for Claude 5 generation models》与 Claude Code skills 文档，27 个 skill 与公共说明约 3675 行减到 3168 行，tykit 专用测试步骤挪进 shared/tykit-test-steps.md；顺带修掉一批错指令（评审门要等全部验证 subagent 回齐、go 读的状态键名、claude-plan-review 的输出文件名、design 对数值的矛盾说法、代码审查描述里的先后顺序、commit-push 写死的旧模型署名、--auto 下重复推进到 plan 等）；新增 bin/qq-decisions.py 与 bin/qq-bootstrap-state.py 入口，bin/ 下入口统一可执行，各 skill 统一写明脚本走 ${CLAUDE_PLUGIN_ROOT}/bin/<name>。



## [1.19.4] — 2026-10-05

修完 2026-10-04 待修清单 11 条。门：门文件改按会话 id 命名（钩子取 stdin 的 session_id，技能取 CLAUDE_CODE_SESSION_ID），Windows 上 $PPID 恒为 1、全机共用一扇门的问题消失；审查门改由四个审查脚本在审查真跑完时自己立，命令文本里只是出现脚本名不再误立门，门只管主 agent；编译门修活（原来调了不存在的 qq_detect_engine 退 127），只在编译定性失败（退 1 且有落在项目文件上的错误位置）时立门，按会话 + 项目隔离，报错文件、触发文件、错误里点名的类型、新建文件、项目外文件仍可改，linked worktree 不再被当成 virgin 项目；两道门的拦截都改用 exit 2（PreToolUse 退 1 不拦）；auto-compile 的编译错误与门的提示现在真能送到模型。其余：项目外的 .cs 不再触发自动编译；有官方 Unity CLI 描述文件的项目改用 unity command recompile 编译、不再把 Unity 窗口拉到前台（Auto Refresh 关着时改已有 .cs 会退 2 并提示重导入，不再假绿）；/qq:test 支持官方 CLI 跑法（EditMode detach + job，PlayMode 异步 + 状态文件，-- --timeout 86400，按 Summary.Failed / 跳过数判红绿）；技能说明按项目实际通道给 tykit 或官方 CLI 的写法（新增 shared/unity-live-state.md、shared/unity-cli-reference.md）；auto-sync 没有 install-state.json 时静默、老状态自动补 selectedModules、按 LF 比较不再因 CRLF 重写；配置支持 YAML 行内写法，解析不了就报出文件、行号和键名（行为变化：旧代码当字符串接受的非法 YAML 现在报错）；qq-release.sh 要求整份 test.sh 全过、额外改动须 --include-dirty、未跟踪文件永不提交。test.sh 的假编辑器桥改成原子刷新心跳，修掉 Windows 上 godot 用例约 1/3 的偶发失败。



## [1.19.3] — 2026-10-04

修 1.19.2 回归：Claude Code 在 Windows 上用盘符路径（C:/…）调钩子，1.19.2 的纯 bash 取目录只认 / 开头的绝对路径，拼上当前目录后找不到 detect.sh，五个钩子每轮报 non-blocking 错误、形同停用。现在盘符路径与反斜杠路径都当绝对路径处理；test.sh 加了三种路径写法、从无关目录调起七个钩子调用的回归。



## [1.19.2] — 2026-10-04

钩子提速：挂在每条 Bash、每次 Edit/Write 和每次收尾上的钩子先用 bash 内建判「这次显然无事」就退出，不再每次起 uname、python 探测、git、python 读配置那一串进程——机器一忙那串进程会超过钩子 2～5 秒上限被砍，实测两天 33537 条 Bash 有 8226 条因此多等 5 秒以上。快路径中位约 70 毫秒（原 0.5～2.4 秒），判定结果不变（新旧 24 例逐字一致）。已知未改：compile-gate-check 对源文件调用未定义的 qq_detect_engine 退出 127，编译红灯拦截一直没生效；review gate 按 $PPID 区分会话，而 Windows 上钩子的 PPID 恒为 1，各会话共用一个 gate 文件。



## [1.19.1] — 2026-10-01

codex 审查不再留下陈旧的 .git/index.lock：code-review.sh / plan-review.sh 调 codex 时，进程环境与沙箱内 shell 都带 GIT_OPTIONAL_LOCKS=0。此前只读沙箱里的 git status 会建出删不掉的 0 字节锁，挡住之后所有 git 提交。



## [1.19.0] — 2026-10-01

codex 审查适配新模型（如 gpt-6.1-sol）：推理强度默认取模型支持的最高档（ultra 等，从 codex 的 models_cache.json 读，按项目级 .codex/config.toml 或 $CODEX_HOME/config.toml 的 model 解析），不再写死 high、也不跟随 config.toml 里的低档；--effort 接受模型支持的任意档，config 表示沿用 config.toml。提示词改走 stdin（Windows 长 argv 会被截断），stderr 不再混进审查结论。CLI 过旧、不认识配置里的模型时给出升级提示；codex 失败或结论写不进去时脚本返回非零。python 探测跳过 Windows 应用商店的 python3 别名。



## [1.18.0] — 2026-09-30

Drop the tykit auto-resurrection sources and turn silent fallbacks into hard failures: Editor detection now reads the official Unity CLI descriptor and refuses to run (exit 2) instead of falling back to batch mode, and preflight no longer writes com.tyk.tykit into Packages/manifest.json. Add the doc-sync skill. Keep SimulatedInputCleaner out of production builds.



## [1.17.0] — 2026-07-11

Codex review scripts (plan-review.sh / code-review.sh) now accept ultra as an explicit reasoning effort and, when no effort is specified, inherit a non-none model_reasoning_effort from ~/.codex/config.toml instead of silently downgrading it to high; the forced-high fallback now only applies when the user config leaves effort unset/none.



## [1.16.28] — 2026-04-07

Fix two long-standing reliability bugs in scripts/qq-release.sh itself — motivated by the v1.16.27 release which live-demonstrated both of them. Bug A: the script previously read the version from local plugin.json and bumped without fetching origin/main first, so if another session / concurrent release had advanced the remote, it would bump to an already-taken version number. The push would fail, but only *after* the local release commit was already created — forcing a manual git reset --hard + rebase + full re-run (two complete test.sh passes, ~5 minutes of wasted CI). v1.16.27 release hit this exactly once. Fix: inject a fetch + 'git merge-base --is-ancestor origin/main HEAD' check between arg parsing and version derivation. If local is behind, refuse with a clear list of missing commits and a 'git pull --rebase origin main' hint; version derivation now reads the freshly-synced plugin.json on retry. Bug B: the post-push CI watch used 'sleep 2 + gh run list --limit 1' to find the run to watch. GitHub registration is often slower than 2 seconds, so the script frequently grabbed the *previous* release's run and reported 'CI green' based on that — CLAUDE.md even documented 'always re-confirm with gh run list --limit 2 --branch main' as a live workaround, which is itself evidence the script was broken. v1.16.27 demonstrated this live: the script reported CI green citing run 24081253247 (which was v1.16.26's Validate run) while the real v1.16.27 Validate run 24086382464 was still in_progress. Fix: capture COMMIT_SHA_FULL (git rev-parse HEAD) right after the release commit, then poll 'gh run list --workflow Validate --json databaseId,headSha' with a headSha filter and exponential backoff (1+2+4+8+15 = 30s total patience). If no run is found, print a warning and hand off to manual verification instead of blindly watching the wrong run. Both paths hand-tested: happy path dry-run walks cleanly through the new sync check; sad path (clone + 'git reset --hard HEAD~2' to simulate behind-remote) refuses with the expected message and exit; the Bug B jq filter returns the correct run 24086382464 for v1.16.27's HEAD SHA against real gh data. Script grows from 376 to 429 lines (+53), no existing functionality touched.



## [1.16.27] — 2026-04-07

Revert the bc146cb 'codex review subcommand' experiment and permanently route code-review.sh through codex exec. Two reasons: (1) codex-cli 0.118.x has a clap parser conflict where --base / --commit / --uncommitted are mutually exclusive with [PROMPT] despite --help listing both, so every Path A call with a custom prompt errored out with 'the argument --base <BRANCH> cannot be used with [PROMPT]' — bc146cb's manual validation happened to use a prompt-less invocation so the regression slipped through. (2) codex review natively has no --files / --ext scope, and flexible-scope review (not just branch diff) is the primary use case. Fix is surgical: drop HAVE_REVIEW_SUBCMD detection, USE_REVIEW_SUBCMD flag, the Path A branch, the per-run 'Path A disabled' note, and the surrounding if/else scaffolding; dedent the codex exec body; rewrite the header comment to document both reasons. Script drops from 301 to 239 lines (-62 / -20%). End-to-end verified across --base / --commits / --files / --ext in a throwaway git repo with a codex stub. Also fixes two stale claims in skills/codex-code-review/SKILL.md about the script preferring codex review + requiring >= 0.118 for the subcommand — both now correctly describe codex exec with the Unity 18-rule checklist inlined in the prompt.



## [1.16.26] — 2026-04-07

Hot-fix v1.16.25 CI failure: skip clone_copy_tree hardlink fallback test on macOS. The macOS clonefile path (cp -cR) runs before hardlink is attempted, so allow_hardlink=True returns clonefile not copytree, making the fallback test premise unverifiable on that platform. Test 5 was already gated to macOS-skip; test 6 now matches. No production code change. v1.16.25 functionality is unchanged and verified on Linux/Windows where hardlink actually runs.



## [1.16.25] — 2026-04-07

v1.16.25 closes the EnterWorktree completion gap discovered when an agent's Phase 0 dispatch failed with 'scripts/platform/ missing'. New 'seed-local-runtime' subcommand finishes what EnterWorktree starts: copies LOCAL_RUNTIME_PATHS (scripts/, .mcp.json, AGENTS.md, CLAUDE.md, qq.yaml), baseline state files, baseline run records, and writes .qq/state/worktree.json metadata so the new worktree behaves identically to a command_create-created one. Without it, every qq script in the new worktree exits 127 because scripts/platform/detect.sh is missing, and 5+ downstream consumers (commit-push Type B closeout, qq-codex-exec --add-dir injection, qq-project-state.py, qq-doctor.py, build_status flags) silently treat the worktree as unmanaged. Validation uses git common-dir matching plus 'git worktree list --porcelain' membership (NOT --show-toplevel, which differs by design between linked worktrees). clone_copy_tree gains an allow_hardlink parameter scoped strictly to Unity (Library is the only currently-supported engine cache that's safe to alias — Godot's uid_cache.bin and Unreal's UBT manifests are rewritten in place and would corrupt the source). Hardlink path uses a sibling staging directory with atomic rename: on partial failure (cross-device, unsupported FS), the staging dir is rmtreed and the function falls through to shutil.copytree on a clean target — preventing the catastrophic case where copytree's O_TRUNC on a partially-hardlinked file would write through the shared inode and corrupt the source's Library cache. On Windows (no rsync, no clonefile), this turns multi-GB Library seed from a 30-120 second real-byte copy into sub-second per-file os.link. /qq:execute and /qq:go SKILL.md updated to call seed-local-runtime then seed-runtime-cache (no --source, so metadata is authoritative). 6 new test.sh checks via TDD, full test.sh 384/384 green. Built test-first; followed two rounds of codex-plan-review (4 + 3 findings, all verified by parallel subagents, all incorporated).



## [1.16.24] — 2026-04-07

Comprehensive structural fix for the v1.16.22 README sync failure class. Four root causes are now mechanically enforced instead of relying on agent discipline: (a) NEW test.sh section 5f cross-language link discipline check — flags any docs/<lang>/X.md link to ../<other-lang>/Y.md when docs/<lang>/Y.md exists, with README.md ↔ README.md exempted as legitimate language switchers; (b) NEW qq-release.sh always-on pre-flight runs the README sync drift check (already in test.sh 5d) and the new cross-language link check at release time, BEFORE any commit, regardless of --skip-tests — closing the loophole where v1.16.22 was released because --skip-tests bypassed the entire section 5 pre-flight; (c) NEW HTML comment block above the Chinese half of root README explicitly warning agents that the section is auto-generated from docs/zh-CN/README.md, including the correct edit-then-sync workflow and noting that CI enforces it; (d) the existing test.sh 5d sync drift check is unchanged because it caught v1.16.22 at CI time, but B is its commit-time complement so the failure cannot reach remote in the first place. Together this means the v1.16.22 sequence (edit zh-CN README → forget to sync → use --skip-tests → push broken release → CI red → hot-fix release) is mechanically impossible going forward.



## [1.16.23] — 2026-04-07

Hot-fix v1.16.22 readme rollout: (a) three links in docs/zh-CN/README.md were pointing to docs/en/* instead of the existing zh-CN siblings (tykit-mcp.md, tykit-api.md, worktrees.md), (b) the root README.md is a bilingual file whose Chinese half is generated from docs/zh-CN/README.md by scripts/qq-sync-readme-zh.py — v1.16.22 updated the English half and docs/zh-CN/README.md but never ran the sync, leaving the root README's Chinese half stuck on the old 12-line Quick Start and tripping the CI structural check 'root README Chinese half drifts from docs/zh-CN/README.md'. v1.16.23 fixes the three zh-CN links and runs the sync script, so the bilingual root README is now consistent across both halves and CI passes. Behavior unchanged — pure docs sync.



## [1.16.22] — 2026-04-07

Rewrite README Quick Start as an ROI-focused 5-step onboarding guide (en + zh-CN). The previous Quick Start was 12 lines — a flat code block + one sentence — which left new users with no guidance on which of the 26 commands actually matter, when to escalate work_mode, what to skip in week one, or how to avoid the most common ceremony pitfalls. The new version follows the 80/20 principle: (1) work_mode selection table with the explicit warning that the most common new-user mistake is leaving the project on hardening by default, (2) the 4-command happy path /qq:go → /qq:execute → /qq:test → /qq:best-practice covering 90% of work, (3) three concrete templates for feature dev / bug fix / pre-merge gate, (4) a 'do not touch in week one' list (bootstrap, heavy doc ceremony, cross-model review on every change, --auto, custom profiles), (5) CLAUDE.md customization with 6 example Unity-project hard rules positioned as the highest-ROI customization. Adds two explicit anti-patterns (do not read raw .qq/runs/*.json in prompts, do not run cross-model review after every small edit) and four week-one self-check questions for diagnosing whether the workflow is actually saving time vs just adding ceremony noise. ja/ko READMEs not yet updated and remain on the old thin Quick Start until the next i18n batch.



## [1.16.21] — 2026-04-07

Fix two related worktree bugs in /qq:execute and /qq:go that surfaced when an agent (a) silently invented a '--no-worktree semantics' to bypass the worktree guard on encountering an untracked plan file, polluting main with a 24-step plan execution; and (b) called EnterWorktree which silently branched the new worktree from develop instead of the current feature branch (u/tyk/DPP-961-...), losing a freshly-committed plan commit and forcing a cherry-pick recovery. The Worktree Guard section is now strict — only three skip conditions are allowed (already in a worktree, literal --no-worktree token, or trivially small plan), agent-invented bypasses are explicitly forbidden, common obstacles like 'plan is untracked' get a corrective fix table ('git commit the plan first, then enter worktree'), and silent skips are banned. After EnterWorktree runs, the skill now mandatorily captures the source HEAD beforehand and verifies via git merge-base --is-ancestor that the new worktree's HEAD includes the source HEAD; if EnterWorktree branched from the wrong ref, the skill auto-recovers via git reset --hard SOURCE_HEAD (because the new worktree branch has no commits of its own yet). Cherry-pick is documented as NOT sufficient — it brings commits over but leaves the merge-base wrong, which corrupts later git diff source...HEAD scoping. Same fixes mirrored to /qq:go's Worktree Isolation section.



## [1.16.20] — 2026-04-07

Unify the Chinese README via a generator + drift check, complementing v1.16.19 (review script bin/ path fix from a parallel session). The Chinese content used to live in two parallel files (root README's Chinese half and docs/zh-CN/README.md), translated independently in different sessions and gradually drifting apart — different section titles, different phrasing, different table cells in some places translated and others left in English. This release collapses both onto a single canonical source. New scripts/qq-sync-readme-zh.py reads docs/zh-CN/README.md (the canonical), strips the title + lang nav, rewrites relative paths to be repo-rooted (../../X → X, ../X → docs/X, bare → docs/zh-CN/X), and replaces the block between the Chinese h2 and the project footer in root README. Modes: --check (default, exit 1 on drift), --write (rewrite root in place), --print (debugging). test.sh section 4 enforces the contract by running --check after the tykit coverage ratchet, failing CI with a clear DRIFT message if anyone forgets to run --write. The lang nav 中文 link in the root README now points to the in-page anchor (#中文) instead of navigating to docs/zh-CN/README.md, so Chinese readers see the content directly on the GitHub project page. docs/zh-CN/README.md still exists as the canonical editing target and a fallback for direct navigation. CLAUDE.md Conventions documents the contract: edit the canonical, run --write, commit both, and let test.sh catch forgotten syncs.



## [1.16.19] — 2026-04-07

Fix 4 review skills (codex-plan-review, codex-code-review, claude-plan-review, claude-code-review) that told agents to invoke scripts as bare commands like 'plan-review.sh <file>'. The qq plugin never puts its scripts on PATH, and install.sh's permission allowlist only covers relative-path variants ('./scripts/X', 'scripts/X'), so bare invocation was unreliable from day one — it only 'worked' when agents happened to use relative paths or jumped straight to the fallback. Today a real agent hit exit 127 on 'plan-review.sh' and had to manually switch to the ${CLAUDE_PLUGIN_ROOT}/bin/ fallback mid-run. All four SKILL.md files now use ${CLAUDE_PLUGIN_ROOT}/bin/<script>.sh as the canonical invocation (absolute path, cwd-independent, env var injected by Claude Code for every plugin context), and the top-of-skill callout was reworded from 'bare command with fallback' to 'use ${CLAUDE_PLUGIN_ROOT}/bin/, bare is NOT reliable'. Non-review scripts like unity-test.sh are untouched — they continue to work through install.sh's relative-path allowlist.



## [1.16.18] — 2026-04-07

Honest sourcing pass on the README. Adds a verified/experimental status callout to all five language READMEs (English half + Chinese half of root README, plus docs/zh-CN, docs/ja, docs/ko) right under the language nav, before the Why qq section. The callout makes the actual support level visible: Claude Code + Unity 2021.3+ on macOS or Windows is the verified path (daily-driven, end-to-end battle-tested), and Godot / Unreal / S&box adapters plus non-Claude hosts (Codex CLI, Cursor, Continue, other MCP hosts) are experimental scaffolds. The non-Unity adapters have CI smoke tests and bridge code in place but no one has yet shipped a real game on any of them. Bug reports and PRs are how an adapter graduates to verified. Also tags non-Unity rows in the Engines table with 🧪 preview markers (Unity gets ✅ verified) and rewrites the prose under the table to drop the previous runtime parity framing. Hero tagline corrected from 'verified inside Unity, Godot, Unreal, and S&box' to the neutral 'across Unity, Godot, Unreal, and S&box'. The previous wording overclaimed and could lead users to expect a level of support that does not yet exist for non-Unity engines.



## [1.16.17] — 2026-04-07

Add tykit command coverage audit (scripts/qq-tykit-coverage.py) and integrate it into test.sh as a regression ratchet, complementing v1.16.16's bridge coverage work. Where v1.16.16 closed the Python MCP bridge gap (89/89 tykit commands now ergonomically exposed via unity_editor instead of unity_raw_command), this release closes the test coverage visibility gap on the C# side: the audit walks packages/com.tyk.tykit/Editor/Commands/*Commands.cs to extract every CommandRegistry.Describe call, then walks Tests/Editor/*.cs to check whether each command name appears as a literal string in any test file. Result: 89 registered tykit commands, only 11 with test references (12%), 78 uncovered. test.sh section 4 enforces TYKIT_MAX_UNCOVERED=78 — the gap cannot grow, only shrink. As tests land in v1.17.x the threshold ratchets down each release until parity. The audit script supports --strict, --max-uncovered N, --json, --project flags for both standalone use and CI integration. Why this matters: tykit v0.5.0 shipped roughly 50 new commands across reflection / prefab / physics / asset / UI / prefs / batch / main-thread recovery (commits dfbe63b, fabc8a3, 81b0bbe) but C# test coverage did not follow at the same pace, leaving 9 of 13 command classes (Animation, Hierarchy, Input, Physics, Prefab, Screenshot, Test, UI, Visual) with zero dedicated tests. This audit makes that gap visible and is a prerequisite for promoting the Evaluator layer (core-roadmap.md short-term) which depends on tykit being a trustworthy capability provider. Also closes issue #3 (claude-plan-review.sh script-name mismatch + codex CLI dependency + Windows git-bash failures) — all three points were resolved across v1.13.x through v1.16.x and verified by test.sh review-script-symmetry section.



## [1.16.16] — 2026-04-07

Tykit MCP bridge now exposes 89/89 commands ergonomically (added request-script-reload to unity_editor action dict, closing the last raw-command-only gap). New shared/tykit-first.md captures the when-to-use-tykit-vs-read-code decision rule with 14 concrete scenarios, linked from tykit-reference.md and from the codex-code-review, claude-code-review, explain, and self-review skills so verification subagents reach for live runtime queries before falling back to source reading.



## [1.16.15] — 2026-04-07

Documentation mirror pass: bring zh-CN, ja, and ko READMEs to parity with the v1.16.7 English restructure (new 'Why qq' / 'なぜ qq か' / '왜 qq인가' pitch, How it works 4-layer breakdown, Install agent table, all 26 commands including bootstrap / post-design-review / design-research that were previously missing, tykit v0.5.0 + listener-thread main-thread recovery story, refreshed FAQ). docs/zh-CN/hooks.md fully rewritten to mirror docs/en/hooks.md from v1.16.14 — adds compile-gate, auto-pipeline-stop, auto-sync, SessionStart resume hints, qq_hook_input fallback note, and an Implementation Notes section. docs/dev/architecture/overview.md hook table extended to cover the same set, with a sentence about the jq → python3 fallback. docs/dev/core-roadmap.md drops the stale 'Unity is the current wedge / can later support Unreal, Godot, custom engines' framing — Godot, Unreal, and S&box are now at runtime parity through Python bridges, not future work — and the Engine Adapters listing enumerates all four current adapters.



## [1.16.14] — 2026-04-07

Documentation pass: rewrite docs/en/hooks.md to cover the full current hook surface (compile-gate, auto-pipeline-stop, auto-sync, SessionStart resume hints — none of which the previous version mentioned), replace the legacy review-gate-{check,set,count,stop}.sh references with the unified review-gate.sh subcommands, document qq_hook_input (jq-first, python3 fallback) so future hook authors stop calling jq directly, clarify pre-push-test.sh is wired through .claude/settings.json (not the plugin hooks.json), and add an Implementation Notes section. Also lands three docs/zh-CN updates: README.md tykit section rewritten for the v0.5.0 60+ command surface plus listener-thread recovery differentiator, configuration.md gains the .qq/state/session-decisions.json row, getting-started.md gains an engine-support callout noting the scenarios use Unity for concrete examples but the same flow works on Godot, Unreal, and S&box.



## [1.16.13] — 2026-04-07

Ship the actual tykit doc content described in v1.16.12's release notes. The v1.16.12 commit bumped the version and added the CHANGELOG entry but qq-release.sh only auto-staged the 3 release-managed files (plugin.json, README badge, CHANGELOG), not the 5 supporting tykit doc rewrites — so the changelog described content that hadn't shipped yet. This release contains: docs/en/tykit-api.md (full ~60-command rewrite organized by category, plus Two HTTP Channels and Main Thread Recovery sections), docs/zh-CN/tykit-api.md (mirror), docs/en/tykit-mcp.md (standard profile 11→15 tools, new examples for unity_physics / unity_object reflection / unity_main_thread_health, dedicated Main Thread Recovery section, Fast-Path Routing now mentions qq-compile.sh), docs/zh-CN/tykit-mcp.md (mirror), and packages/com.tyk.tykit/README.md (en/zh full rewrite + ja/ko summary refresh). Also fixes qq-release.sh itself: the 'these will be included in the release commit' warning was a lie — it didn't actually stage the listed files. v1.16.13 makes the warning true by auto-staging extra dirty files into the release commit.



## [1.16.12] — 2026-04-07

Big tykit doc refresh after the v0.5.0 surface expansion (~50 new commands across reflection, prefab, physics, asset, UI, prefs, batch, recovery). Rewrites docs/en/tykit-api.md, docs/zh-CN/tykit-api.md, and packages/com.tyk.tykit/README.md (en + zh + ja + ko sections) to cover the full ~60-command surface organized by category. Updates docs/en/tykit-mcp.md and docs/zh-CN/tykit-mcp.md: standard profile from 11 to 15 tools, new examples for unity_physics / unity_object reflection / unity_main_thread_health, dedicated 'Main Thread Recovery' section, Fast-Path Routing now mentions qq-compile.sh multi-engine dispatcher. Root README tykit section expanded with the v0.5.0 differentiator story (listener-thread GET endpoints surviving blocked main threads — every other Unity bridge dies in this scenario).



## [1.16.11] — 2026-04-06

Add cross-doc link rot lint as test.sh section 5e and fix the 32 broken links it found across docs/. Also fixes a bug in qq-release.sh introduced in v1.16.10 (re.escape leaking into a text.replace call) — caught by the helper's own post-bump lint check on first dogfood.



## [1.16.10] — 2026-04-06

### Fixed
- **Windows: `test.sh` now runs all 10 sections** (was: dying at section 7 → 8 with exit 49 because of the Microsoft Store `python3` alias). The Store alias is on PATH but exits non-zero on `--version`, so several detection sites needed to switch from `command -v python3` (which finds the broken stub) to `"$QQ_PY" --version` (which the stub fails). Coverage on Windows went from **226 ✓ / 0 ✗ across 7 sections** to **369 ✓ / 3 ✗ across all 10 sections** — a 143-test increase that was previously hidden because section 8 never ran on Windows.
- **5 shell scripts** updated from the broken `command -v` pattern to the proven `--version` pattern: `scripts/docker-dev.sh`, `scripts/qq-runtime.sh`, `scripts/qq-doctor.sh`, `scripts/qq-compile.sh`, `scripts/qq-test.sh`. The fix matches the pattern already in `scripts/qq-policy-check.sh` from v1.15.6.
- **9 Python subprocess sites** now use `sys.executable` instead of hardcoded `"python3"`, so child processes inherit the working interpreter instead of re-hitting the Store alias: `scripts/qq-project-state.py:235`, `scripts/qq-codex-exec.py:42`, `scripts/qq-doctor.py:444`, `scripts/qq-doctor.py:570`, `scripts/qq_mcp.py:266`, `scripts/qq_mcp.py:282`, `scripts/godot_bridge.py:853`, `scripts/sbox_bridge.py:748`, `scripts/unreal_bridge.py:717`.
- **`scripts/qq-project-state.py` path output normalized to forward slashes** via a new `posix_str()` helper applied to four path fields (`project_dir`, `shared_config_path`, `local_config_path`, `worktree_source_worktree_path`). Previously, Windows backslashes broke any test or downstream tool that used `.endswith(".qq/local.yaml")` style suffix checks.
- **`scripts/qq-codex-exec.py:run_codex()` resolves `codex.CMD` on Windows** via `shutil.which()` before calling `subprocess.run`. Python on Windows can't exec `.CMD` / `.BAT` files via a bare name without PATHEXT resolution; passing the full resolved path works on every OS.
- **`install.sh` is now Windows-clean**: added `QQ_PY` detection at the top (using `--version`, not `command -v`); replaced ~14 hard-coded `python3` subprocess invocations with `$QQ_PY` (excluding the literal `python3` strings inside the Claude permission baseline heredoc, which must stay literal because Claude Code matches them against the user's actual command line); the dependency check itself now uses `--version` so the Store stub is correctly flagged as missing instead of silently passing.
- **`test.sh` now exports `GIT_CONFIG_PARAMETERS="'core.autocrlf=false'"`** at the top, so all git fixtures see autocrlf off. Without this, Windows git autocrlf converted committed files back to CRLF in the working copy, making them appear "modified" relative to the index — which made the worktree closeout test fail with "uncommitted changes" right after committing the fixture.

### Added
- **`scripts/qq-release.sh`** — release helper that wraps the 4×-this-session manual ceremony into one command. Bumps `plugin.json`, the README version badge, and prepends a CHANGELOG entry; runs the v1.16.9 section 5 lint as a pre-flight gate (refusing to release if version-badge ↔ plugin.json drift, skill-count drift, or legacy `review-gate-*.sh` references are present); commits, pushes, and watches CI. Supports `--dry-run`, `--no-push`, `--skip-tests`, `--version X.Y.Z`. Designed to never amend, never auto-skip hooks, and refuse to bundle unrelated working-tree changes silently.

- **`test.sh` now exits 0 on Windows** (was: exit 49 → exit 1 → exit 0). Final result: **370 ✓ / 0 ✗ / 3 ∅** across all 10 sections. The 3 skipped tests are gated on `IS_WINDOWS` because they create fake bare-name executables (`codex`, `UnrealEditor-Cmd`, `dotnet`) that Linux can shebang-exec but Windows can't run via PATHEXT. The skip helper (`skip()`) and a new `IS_WINDOWS` detection were added at the top of `test.sh`. The skipped tests are: `qq-codex-exec isolates the current qq MCP server when multiple qq servers are registered`, `unreal-compile invokes the project-local compile check through UnrealEditor-Cmd`, `qq-compile and qq-test route S&box projects onto dotnet build/test targets`. Linux CI runs all three normally.
- The unreal-compile and sbox tests also got partial path-normalization improvements (`replace("\\", "/")` + `.as_posix()` on the expected paths) so the assertion is OS-independent at the comparison layer; the OS gate is still needed because the underlying log content can also have path differences in earlier args. Future work: drop the gate once the gen path is fully normalized.
- **`scripts/qq-auto-sync.py`** + **`scripts/qq_internal_git.py`** — small auto-repair feature: when `auto-sync.sh` runs at session start, if the project's local `core.hooksPath` is set to the silently-broken default `.git/hooks/`, repair it. Only acts on the local config; never touches global / system git config or user-chosen custom hook directories. Required by the qq-doctor test fixtures that v1.16.10's Windows-clean test.sh now exposes.

## [1.16.9] — 2026-04-06

### Added
- **`test.sh` README consistency lint extended** with four new checks (section 5):
  1. Skill count consistency across the three language READMEs (`docs/zh-CN/README.md`, `docs/ja/README.md`, `docs/ko/README.md`) — regex covers English, Chinese 个, Japanese 個, and Korean 개.
  2. README version badge matches `.claude-plugin/plugin.json` version field — catches the kind of badge drift we had between v1.13.0 and v1.16.6 unnoticed for several releases.
  3. No legacy `review-gate-{check,set,count,stop}.sh` references anywhere in `docs/` or `templates/` — the unified `review-gate.sh <subcommand>` form is now enforced by CI.
  4. (Future-proofing the same shape for any other split-script consolidation we do.)

### Changed
- **`docs/dev/agent-integration.md`** — updated three sections to reflect multi-engine reality: the qq/Claude transport list now references `qq-compile.sh` / `qq-test.sh` (multi-engine dispatchers); the Adapter Boundary section no longer claims Unity is the only strongly implemented adapter family (Godot, Unreal, S&box are at runtime parity); the Operational Guidance section now uses Unity tool names as concrete examples but explicitly notes the same patterns apply to `godot_*` / `unreal_*` / `sbox_*`.

### Notes
- Survey agents during the v1.16.7 / v1.16.8 cleanup produced multiple false positives (claimed stale items in `templates/CLAUDE.md.example`, `templates/AGENTS.md.example`, `packages/com.tyk.tykit/README.md` ja/ko sections, `docs/dev/qq-project-state.md` field naming, `docs/dev/qq-benchmarks.md` suite files, `scripts/docker-dev.sh`). All were verified by grep / Glob and confirmed not stale. Future survey passes should require agents to include grep-verifiable line refs or run their own grep first.

## [1.16.8] — 2026-04-06

### Changed
- **README.md Chinese section rewritten** to mirror the new English half: control-plane pitch ("游戏开发 agent 的控制平面，闭环 — 编译、测试、审阅、交付"), tightened prose, lifecycle-aware narrative woven into "为什么是 qq", "工作原理" promoted next to the intro with a 4-layer breakdown, four `<details>` install collapsibles consolidated into a single connect-your-agent table. Banner added in v1.16.7 removed; English and Chinese halves are now in sync. Total README size 601 → 466 lines (-22.5%).
- **Translated READMEs (`docs/zh-CN/README.md`, `docs/ja/README.md`, `docs/ko/README.md`)** — fixed stale "23 commands" → 26 in all three; dropped "Windows preview" labels (Windows 1.15.x / 1.16.x hardening is now reflected); Chinese FAQ Windows answer expanded with the recent Windows fixes (LF, path normalization, Python Store alias, jq fallback).
- **`docs/en/hooks.md` and `docs/zh-CN/hooks.md`** — updated all 8 references each from the legacy split scripts (`review-gate-{check,set,count,stop}.sh`) to the unified `review-gate.sh <subcommand>` form.
- **`docs/en/cross-model-review.md` and `docs/zh-CN/cross-model-review.md`** — same `review-gate-stop.sh` → `review-gate.sh stop` cleanup.
- **`docs/dev/architecture/overview.md`** — opening paragraph rewritten to match the new pitch + multi-engine framing; "Smart Compilation Stack (Unity)" section replaced with "Smart Compile Dispatch" that documents the `qq-compile.sh` multi-engine entry point and per-engine common files.
- **`docs/en/getting-started.md`** — added an opening note that the Unity examples in the scenarios apply equally to Godot, Unreal, and S&box; the runtime auto-detects the engine.
- **`docs/en/configuration.md`** — added `.qq/state/session-decisions.json` (cross-skill decision journal) to the file table so readers know `/qq:go` consults it for cross-skill coherence.
- **`templates/qq.yaml.example`** — removed the stale `context_capsule:` block; Context Capsule was deleted in v1.10.0, the template was a forgotten residue.
- **GitHub repo metadata** — description updated to match the new control-plane pitch; topics swapped: dropped 3 vague internal-sounding ones (`cid`, `harness-engineering`, `context-engineering`), added 4 missing engine / interop topics (`godot`, `unreal`, `sbox`, `mcp`).

## [1.16.7] — 2026-04-06

### Changed
- **README rewrite (English half)** — sharper pitch ("The control plane for game-dev agents. Close the loop — compile, test, review, and ship — verified inside Unity, Godot, Unreal, and S&box."), tightened prose, the lifecycle-aware narrative woven directly into "Why qq", "How it works" promoted to immediately after the intro, the four engine bridges treated as runtime parity throughout. Version badge bumped to v1.16.6, "preview" label dropped from the platform badge to reflect the 1.15.x / 1.16.x Windows hardening. Install section's four `<details>` collapsibles consolidated into a single connect-your-agent table. The Chinese section is unchanged this pass and now carries a banner pointing to the English section as canonical.
- **`.claude-plugin/plugin.json` description** — replaced the feature-list paragraph with the new control-plane pitch, aligned with README hero.
- **`CLAUDE.md` (project root) full rewrite** — corrected stale claims ("Unity developer-loop runtime" / "22 skills" / "Unity 2021.3+"). Now: multi-engine runtime, 26 skills, four engines, accurate hook surface (compile gate, review gate, session-start auto-sync, decision journal), `qq-compile.sh` multi-engine dispatcher, unified `review-gate.sh` with subcommands, mention of `qq_hook_input` shared helper.
- **`AGENTS.md` cleanup** — removed Context Capsule residue (Context Capsule was removed in v1.10.0 but the trust-level description still referenced it). Generalized "Unity-specific validation" to "engine-specific validation" so the host / Docker split rule reads correctly for Godot / Unreal / S&box work too.

## [1.16.6] — 2026-04-06

### Fixed
- **Hook scripts no longer require `jq`** — all 6 Bash/Edit/Write/Agent hook scripts (`auto-compile.sh`, `compile-gate-check.sh`, `pre-push-test.sh`, `review-gate.sh`, `skill-modified-track.sh`) now use a new `qq_hook_input` helper in `qq-runtime.sh` that prefers `jq` when available and falls back to `$QQ_PY` (python3) when it isn't. Previously, Windows users without `jq` on PATH saw repeated `PreToolUse:Bash hook error` / `PostToolUse:Bash hook error` on every Bash tool call because `set -euo pipefail` + `jq: command not found` (exit 127) crashed the scripts. The fallback keeps hooks working on any box that has python3 (already a hard dependency).

## [1.16.5] — 2026-04-06

### Fixed
- **Windows hook execution** — `.gitattributes` now forces LF line endings for `.sh` and `.py` files. Previously, Windows `core.autocrlf=true` converted hook scripts to CRLF on checkout, causing Git Bash to fail with "No such file or directory" errors when executing hooks (bash interprets `\r` as part of the path).

## [1.16.4] — 2026-04-06

### Added
- **Token efficiency spec** at `docs/qq/main/token-efficiency-spec.md` — analysis of model tiering, incremental plan context, dynamic max_turns, smart diff. Implementation landed in maliang-orchestrator (separate repo).

### Notes
- v1.16.3 was released as a hotfix bundle but missed CHANGELOG entries for several earlier improvements; v1.16.4 catches up the docs.

## [1.16.3] — 2026-04-05

### Added
- **Self-review directives** in design/plan/execute skills — agent self-checks before saving
- **Completeness validation** in execute — checks for stubs, empty methods, TODO markers after each step
- **Decision journal** (`qq-decisions.py`) — tracks cross-skill design decisions in `.qq/state/session-decisions.json`
- **Unified review gate** (`review-gate.sh`) — consolidated 4 gate scripts into one with subcommands

## [1.16.2] — 2026-04-04

### Fixed
- **Windows 全面兼容**：benchmark runner 用 Git Bash 完整路径替代 bare `bash`（避免 WSL 截获）；solver JSON 用 `{python}` 占位符替代硬编码 `python3`；shell solver 在 Windows 用 bash 替代 zsh；subprocess 加 `errors="replace"` 防 UnicodeDecodeError
- Windows 本地 5 个 benchmark suite 29 个用例全部通过

## [1.16.1] — 2026-04-04

### Fixed
- **Windows 全量路径修复**：7 个文件共 23 处 `str(path.relative_to())` 改为 `.as_posix()`，所有路径输出统一 `/` 分隔符
- benchmark runner Windows 上 `.sh` 文件自动加 `bash` 前缀

## [1.16.0] — 2026-04-04

### Fixed
- benchmark runner 用 `sys.executable` 替代 `shutil.which("python3")`（Windows 兼容）
- review gate 只在有运行时代码变更时触发（doc-only 不拦截）
- 更新所有 eval benchmark 断言适配 add-tests gate + review gate 新逻辑

## [1.15.9] — 2026-04-04

### Fixed
- `should_recommend_add_tests` 简化：有运行时变更 + 编译通过 + 无测试文件变更 → 推荐 add-tests（所有模式）
- review gate 只在有运行时代码变更时触发（doc-only 改动不拦截）
- 更新 eval benchmark 断言适配新的 recommend_next 逻辑

## [1.15.8] — 2026-04-04

### Fixed
- `should_recommend_add_tests` 改为检测"有运行时代码但无测试文件变更"，而非"测试没跑"。修复新功能代码通过旧测试后直接跳到 commit-push、不补测试的问题
- `recommend_next` 在 commit-push 前增加 add-tests 检查门（review → add-tests → commit-push）

## [1.15.7] — 2026-04-04

### Fixed
- review 脚本自动检测主分支（develop → main → master），不再硬编码 `main`
- branch diff 为空时自动 fallback 到 uncommitted changes（而非报 "no changes found" 退出）
- 同时修复 `code-review.sh` 和 `claude-review.sh`

## [1.15.6] — 2026-04-04

### Fixed
- `qq-policy-check.sh` 内嵌 Python 中 `python3` 硬编码改为 `sys.executable`（Windows 兼容）
- `qq-policy-check.sh` QQ_PY fallback 用 `--version` 替代 `command -v`（避免 Windows Store alias）

## [1.15.5] — 2026-04-04

### Fixed
- auto-sync 在无 `selectedModules` 时全量同步 plugin scripts/ 目录，修复 `code-review.sh` 等 workflow 脚本缺失问题

## [1.15.4] — 2026-04-04

### Fixed
- execute 完成后推荐顺序改为 review → test → commit-push，不再直接推荐 commit

## [1.15.3] — 2026-04-04

### Changed
- **code review 默认审查未提交代码**：`claude-code-review` 和 `codex-code-review` 的默认 scope 从 `develop...HEAD`（branch diff）改为 `git diff HEAD`（uncommitted changes）。修复"代码没 commit 导致 review 找不到 diff"的问题。
- review skill description 精简，明确使用时机："Use after /qq:test passes, before /qq:commit-push"

## [1.15.1] — 2026-04-04

### Changed
- **恢复 per-phase review**：实测证明 review 能抓到编译抓不到的逻辑错误（如"每次伤害触发声望"应为"仅击杀时触发"、"状态存在非持久对象上"）。review prompt 聚焦行为正确性而非类型正确性。

## [1.15.0] — 2026-04-04

### Added
- `bin/` wrapper 脚本（14 个），Claude Code 自动加入 PATH，SKILL.md 裸命令调用
- `qq-run-record.py --state-only` flag，只写 state 不写 runs/

### Changed
- 所有 SKILL.md 中 `./scripts/xxx` → 裸命令（兼容 Claude Code + Codex）
- review_gate hooks 改用 `--state-only`，不再往 runs/ 写记录
- **`/qq:execute` 精简**：移除 per-phase review subagent，只保留编译验证 + checkpoint。质量把关由完成后的 `/qq:best-practice` + `/qq:claude-code-review` 负责。

### Fixed
- `hooks.json` 用 `${CLAUDE_PLUGIN_ROOT}` 替代 `git rev-parse`
- Windows `python3 --version` 检测替代 `command -v python3`（避免 Store alias）
- `windows.sh` 加 Unity Hub `editors-v2.json` 查找

## [1.14.1] — 2026-04-04

### Fixed
- execute per-phase review 标记为 mandatory（"NOT optional"），防止 agent 跳过
- 删除无关的 script path fallback 行

## [1.14.0] — 2026-04-04

### Changed
- **`/qq:execute` coordinator 模式重构**：
  - 独立 phase 可并行 dispatch + 并行 review；依赖 phase 严格串行 + review gate
  - 编译失败明确 dispatch fix subagent（主 agent 不写代码）
  - review subagent 传入 prior phase 接口代码作为上下文
  - 支持非线性 phase 顺序（按 plan 指定顺序执行）
  - 小任务 3+ 文件也 dispatch review subagent
  - 禁止写 plan 文件或进入 plan mode

### Fixed
- CI `grep -P` 改为 python3 提取版本号（macOS 兼容）
- pre-push hook 本地检查版本一致性

## [1.13.3] — 2026-04-04

### Fixed
- auto-sync 支持无 `install-state.json` 的项目（`.qq/` 存在但从未成功跑过 `install.sh`）
- Windows `bin/` 脚本兼容 + 全面 Windows 路径修复

## [1.13.1] — 2026-04-04

### Fixed
- auto-sync hook matcher 从 `startup` 改为空匹配，覆盖 resume/clear/compact 所有 session 事件

## [1.13.0] — 2026-04-04

### Added
- **Plugin Auto-Sync**：`SessionStart[startup]` hook 自动检测 plugin 升级，将新增/更新的 scripts 同步到项目目录。用户只需 `/plugins → upgrade`，下次开 session 自动部署脚本，不再需要手动跑 `install.sh`
- `qq-auto-sync.py`：轻量同步脚本，读写 `install-state.json` 作为唯一 state 源，不需要 jq

## [1.12.1] — 2026-04-04

### Fixed
- `qq-execute-checkpoint.py` 加入 `runtime-core` 安装列表，修复 install 后项目目录缺少 checkpoint 脚本的问题

## [1.12.0] — 2026-04-04

### Added
- **Execute Checkpoint/Resume 系统**：
  - `qq-execute-checkpoint.py`：确定性 checkpoint 脚本（save/resume/clear），用 step 标题文本匹配 checkbox，JSON 为权威源
  - `SessionStart[compact]` hook：上下文压缩后自动注入执行恢复提示
  - `qq-project-state.py` 检测活跃执行，`recommend_next` 自动返回 `/qq:execute <plan>`
- `/qq:execute` coordinator 模式 per-phase 轻量 review（dispatch subagent 检查实现与 plan 一致性）

### Changed
- `/qq:execute` checkpoint 从 Edit plan 文件改为调用 `qq-execute-checkpoint.py` Bash 命令（确定性，不依赖 agent 记忆）

## [1.11.0] — 2026-04-04

### Changed
- **`/qq:execute` 重写**：
  - 执行永远自动，不再逐步问用户确认
  - `--auto` 语义改为"完成后自动走下一步"（best-practice → code-review → add-tests → test → commit-push）
  - 大任务（>8步 / >12文件 / >3模块）自动切 coordinator 模式，每 phase 派 subagent，主 agent 不写实现代码
  - 每步完成后更新 plan checkbox（`- [x]`），支持断点恢复
  - 从 154 行精简到 88 行

## [1.10.0] — 2026-04-04

### Removed
- **Context Capsule 系统**：移除 `qq-context-capsule.py`（~660 行）、capsule 配置、capsule 测试、所有相关 hook 触发和文档。该功能在 Claude Code 端从未被消费，在 Codex 端可被 `.qq/state/` 直接读取替代。
- `qq-codex-exec.py` 中的 `--resume` / `--no-resume` / `--resume-refresh` / `--resume-note` 参数
- `qq_internal_config.py` 中的 `context_capsule` 配置段（`qq.yaml` 中的 `context_capsule:` 字段将被静默忽略）

### Changed
- `session-cleanup` hook 不再触发 capsule 构建，仅执行 gate 清理和 prune
- `qq-codex-exec.py` 精简为纯 worktree/sandbox/MCP 隔离 wrapper
- `qq-doctor` 输出不再包含 `contextCapsule` 段
- `qq-worktree` create/closeout 不再构建或携带 capsule

### Added
- `/qq:plan` skill 增强：review 步骤必选，优先跨模型 codex review，技术选型时自动调用 `/qq:tech-research`
- `/qq:post-design-review` 独立 skill，主 agent 验证 subagent 结果后再呈现
- 4 个 review skill 统一引用共享 `verification-prompt.md`

### Fixed
- `skills/_shared/` 路径修正为 `shared/`
- codex-exec worktree 测试中残留的 resume 字段断言

## [1.9.0] — 2026-03-31

### Added
- first-party S&box runtime parity:
  - `qq_engine.py` / `qq_mcp.py` now compose S&box as a first-class engine alongside Unity, Godot, and Unreal
  - S&box compile/test/runtime bridge scripts and capabilities
  - bundled S&box editor bridge runtime under `engines/sbox/Editor/QQ/QQSboxEditorBridge.cs`
- modular install planning and a guided onboarding flow:
  - `install.sh --wizard`
  - preset installs: `quickstart`, `daily`, `stabilize`
  - physical install modules resolved from engine/host/profile instead of copying the whole runtime by default

### Changed
- `install.sh` now installs only the selected runtime modules for the current engine/host surface
- `qq-doctor` now reports installed-vs-expected modules and module drift
- `qq-policy-check`, `qq-project-state`, `qq-compile.sh`, `qq-test.sh`, and `qq_mcp.py` now resolve S&box-aware runtime/test flows

### Fixed
- install-time `qq.yaml install` settings now merge correctly with local overrides instead of being reset by missing local config
- `git-pre-push` is no longer installed implicitly just because a heavier workflow profile is selected; it is now explicit opt-in
- `install.sync: true` now actually prunes stale managed runtime files during reinstall

## [1.8.0] — 2026-03-31

### Added
- first-party Unreal runtime parity:
  - `qq_engine.py` / `qq_mcp.py` now compose Unreal as a first-class engine alongside Unity and Godot
  - Unreal compile/test/runtime bridge scripts and capabilities
  - bundled Unreal editor bridge bootstrap under `engines/unreal/python/qq_unreal_bridge.py`

### Changed
- `install.sh` now detects Unreal projects, enables required Unreal project plugins, installs support scripts, and wires the built-in live editor bridge
- `qq-doctor`, `qq-policy-check`, `qq-compile.sh`, and `qq-test.sh` now resolve Unreal-aware runtime/test flows
- trust-level MCP filtering now applies consistently to Unreal raw tools as well as Unity/Godot

### Fixed
- engine-generic MCP composition now keeps trust-level raw-command restrictions intact while adding Unreal runtime delegates
- regression coverage now exercises Unreal provider resolution, compile/test routing, and install-time project bootstrap
## [1.7.0] — 2026-03-31

### Added
- first-party Godot runtime parity:
  - `qq_engine.py` engine registry and engine-aware defaults
  - `qq_mcp.py` as the engine-generic project-local MCP entrypoint
  - Godot compile/test/runtime bridge scripts and capabilities
  - bundled Godot editor bridge addon under `engines/godot/addons/qq_editor_bridge`

### Changed
- `qq-project-state` now uses an engine-agnostic runtime/test status model (`changed_runtime_files`, `changed_test_files`) instead of Unity-only code-change fields
- `install.sh`, `qq-compile.sh`, `qq-test.sh`, and auto-compile hooks now route through the active engine instead of assuming Unity-only project semantics
- project-local Claude/Codex host setup now resolves the correct engine bridge for Unity or Godot projects

### Fixed
- managed worktree and controller tests now declare the target engine explicitly, so runtime verification stays correct in engine-agnostic fixtures

## [1.6.0] — 2026-03-31

### Added
- `/qq:add-tests` as an explicit test-authoring skill for targeted EditMode, PlayMode, and regression coverage

### Changed
- `feature`, `fix`, and `hardening` controller flows now route compile-green code changes to `/qq:add-tests` before `/qq:test` when fresh coverage is still missing
- `workflow-basic` and `lightweight` now include explicit test authoring as part of the default runtime loop
- docs, install output, benchmark suites, and marketplace metadata now reflect the new 23-skill surface

### Fixed
- `qq-worktree cleanup` now prunes copied local runtime artifacts before removal, so consumer linked worktrees no longer get stuck on untracked `qq.yaml` / `scripts/` noise during closeout

## [1.5.1] — 2026-03-31

### Fixed
- `/qq:changes` now persists a meaningful local-change snapshot, so prototype flows can advance from `/qq:changes` to `/qq:commit-push` without forcing the push path
- changes summaries now invalidate immediately after newer local edits, even when the follow-up edit lands within the same filesystem timestamp bucket
- `qq-worktree closeout` now deletes the remote linked branch before removing the managed worktree directory, so the normal closeout path no longer leaves behind a stale remote worktree branch
- runtime change detection now ignores `.qq` and `qq.yaml` config/runtime noise when deciding whether controller flows should treat the project as having unfinished user work

## [1.5.0] — 2026-03-31

### Added
- `qq.yaml` as the single supported shared project config surface, with `.qq/local.yaml` as the per-worktree override
- `qq-config.py` / `qq_internal_config.py` as the new config resolver and CLI entrypoint
- built-in profiles: `lightweight`, `core`, `feature`, `hardening`
- `qq-context-capsule.py consume` as a host-neutral capsule handoff/consume API
- `qq_internal_git.py` for correct git inspection in bare+worktree repo layouts
- qq benchmark suites and reference solver scaffolding:
  - `docs/evals/qq-bench-*.json`
  - `scripts/eval/reference_solver.py`

### Changed
- removed legacy `qq-policy.json` / `.qq/local-policy.json` compatibility; qq now only reads `qq.yaml` and `.qq/local.yaml`
- `qq-project-state`, `qq-doctor`, hooks, install flow, and worktree runtime copying now all resolve through the new config/runtime layer
- `qq-codex-exec.py` now consumes Context Capsules through the host-neutral `consume` API instead of duplicating resume logic
- `qq-worktree create` now copies project-local runtime files required by consumer installs (`qq.yaml`, `.mcp.json`, `.claude/settings.local.json`, `scripts/`, and related handoff artifacts)

### Fixed
- bare+worktree repos now report dirty state, branch state, and controller context correctly
- copied runtime artifacts in managed worktrees no longer block merge-back / cleanup as false-positive dirt
- real Codex E2E now passes on both the root `project_pirate_demo` project and a seeded qq-managed linked worktree

## [1.4.0] — 2026-03-31

### Added
- `qq-worktree.py seed-library` to seed or refresh a managed worktree `Library` from its source worktree

### Changed
- `qq-worktree create` now seeds the source worktree `Library` into the linked worktree when one is available
- `unity-test.sh` now auto-seeds a missing managed-worktree `Library` before falling back to batch mode
- `qq-project-state` and `qq-doctor` now expose managed-worktree Library readiness (`sourceLibraryExists`, `localLibraryExists`, `librarySeedState`, `librarySeedStrategy`)

### Fixed
- real Claude `/qq:test editmode` now succeeds in a qq-managed linked worktree with a seeded `Library`
- real Codex `unity_run_tests editmode` now succeeds in the same qq-managed linked worktree

## [1.3.0] — 2026-03-31

### Added
- `qq-codex-mcp.py` for project-local Codex MCP registration
- `qq-codex-exec.py` for thin Codex execution against the current project/worktree
- qq-managed worktree `closeout` flow with source-branch publication and cleanup
- Dev Container support for repository-side development:
  - `.devcontainer/`
  - `scripts/docker-dev.sh`
  - `docs/containerization.md`
  - `docs/developer-workflow.md`

### Changed
- `qq-worktree create` now copies source compile/test baseline state into linked worktrees so doc-only work can close out without re-running local verification unnecessarily
- `qq-doctor` now reports Codex registration, built-in MCP host verification, and richer managed-worktree publication state
- collaboration E2E docs now reflect real Claude and Codex host coverage on `project_pirate_demo`

### Fixed
- built-in `tykit_mcp` now speaks both framed MCP and Claude's JSONL MCP initialize flow
- real Claude `/qq:test editmode` succeeds on `project_pirate_demo`
- real Codex can execute `unity_run_tests` on `project_pirate_demo`
- `install.sh` now repins existing `com.tyk.tykit` dependencies to the current tested release instead of silently leaving older git revisions in place
- managed-worktree closeout no longer depends on manually adding the source worktree to Codex writable scope

## [1.2.2] — 2026-03-30

### Changed
- `install.sh` now merges a baseline Claude local allowlist for qq state/doctor/compile/test commands in `.claude/settings.local.json`

### Fixed
- fresh consumer installs no longer hit the first `/qq:go` permission wall just to run `qq-project-state.py`

## [1.2.1] — 2026-03-30

### Changed
- `/qq:go` now has stricter controller rules in the shipped plugin:
  - read `qq-project-state.py` before any git/branch heuristics
  - avoid repo-audit style branch summaries by default
  - answer with the current mode/profile/next step first

### Fixed
- real Claude `/qq:go` runs are steered away from expensive fallback repo scans when structured project state is already available

## [1.2.0] — 2026-03-30

### Added
- `docs/todo.md` to track user-facing follow-up issues discovered during E2E validation

### Changed
- `/qq:go` is now explicitly project-state-first and mode-aware in the shipped plugin, instead of relying on conversation/git heuristics as the default controller
- controller artifact routing now treats repo-global design docs as background context unless they match the current task focus or active changes
- compile/test freshness now uses sub-second run timestamps so freshly verified work is not immediately marked stale

### Fixed
- prototype work is no longer incorrectly dragged into `/qq:plan` just because unrelated design docs exist elsewhere in the repo
- stale test results are invalidated after newer local `.cs` changes, and fresh compile runs remain valid in the same second they complete

## [1.1.0] — 2026-03-30

### Added
- Built-in project-local `tykit_mcp` bridge with `unity_*` MCP tools and capability metadata
- `./scripts/qq-doctor.sh` to inspect direct-path vs MCP routing in consumer Unity projects
- Agent integration and consumer rollout docs for validating the published install path

### Changed
- `install.sh` now copies the built-in bridge into the consumer project, wires `.mcp.json`, and pins `tykit` to the tested published revision
- qq now prefers the built-in `tykit_mcp` bridge before third-party Unity MCP backends when MCP is available
- README installation docs now describe the default built-in bridge flow for consumer projects

### Fixed
- Unity test runs now stop Play Mode first and prevent overlapping test executions
- Missing Unity meta files for the mirrored `tykit` package are restored
- `qq-doctor.sh` is shipped as an executable script

## [1.0.0] — 2026-03-28

### Added
- 22 skills (`/qq:*`) covering the full dev lifecycle
- `/qq:go` — lifecycle-aware routing (detect stage, suggest next step, `--auto` mode)
- `/qq:design` — write game design documents from ideas or drafts
- `/qq:plan` — generate technical implementation plans from design docs
- `/qq:execute` — smart implementation with adaptive execution strategy
- `/qq:best-practice` — 18-rule Unity best-practice check
- `/qq:claude-code-review` / `/qq:claude-plan-review` — deep review using Claude subagents
- `/qq:codex-code-review` / `/qq:codex-plan-review` — cross-model review (Claude + Codex)
- `/qq:test` — EditMode + PlayMode tests with runtime error checking
- `/qq:brief` — architecture diff + PR checklist (merged from brief-arch + brief-checklist)
- `/qq:full-brief` — run brief + timeline in parallel (4 docs total)
- `/qq:timeline` — commit history timeline with phase analysis
- `/qq:deps` — `.asmdef` dependency graph + matrix + health check
- `/qq:doc-tidy` — scan repo docs, analyze organization, suggest cleanup
- `/qq:doc-drift` — compare design docs vs code, find inconsistencies
- `/qq:grandma` — explain any concept using everyday analogies
- `/qq:explain` — explain module architecture in plain language
- `/qq:research` — search open-source solutions for current problem
- Auto-compilation hook — edit a `.cs` file, compilation runs automatically
- Smart compilation stack: tykit (HTTP) → Editor trigger → batch mode fallback
- tykit — HTTP server inside Unity Editor for AI agent control
- Codex Review Gate — blocks edits while review verification is pending
- Skill review enforcement — Stop hook blocks session end until `/qq:self-review` runs
- Smart handoff between skills with `--auto` mode for full pipeline execution
- Multi-language README (English, 中文, 日本語, 한국어)
- Plugin marketplace SEO optimization
- `test.sh` — self-test script (shellcheck + JSON + structural checks)
- GitHub Actions CI workflow
- Issue templates (bug report + feature request)

### Fixed
- `install.sh` now copies `scripts/hooks/` subdirectory
- `install.sh` output uses current skill names (`/qq:test`, `/qq:commit-push`)
- Duplicate scripts in tykit `Scripts~/` replaced with symlinks
- Review Gate documentation accuracy (`.cs` and `Docs/*.md`, not "all edits")
- Git added to Prerequisites (hard dependency)
- Claude-only review skills now read `AGENTS.md` for architecture rules
- `claude-plan-review` fallback glob excludes generated review artifacts

## [0.1.0] — 2026-03-27

### Added
- Initial release — Unity Agent Harness for Claude Code
- Core skills: test, st, commit-push, codex-code-review, codex-plan-review, code-review, self-review, explain, research, changes
- Hook system: auto-compile, skill review enforcement
- tykit UPM package
- `install.sh` installer
- Claude Code Plugin format (plugin.json, marketplace.json)
