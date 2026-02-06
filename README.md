# Glowbie

> Self-evolving skill/agent system for Claude Code

A Claude Code plugin that learns from your prompt usage patterns, auto-generates skills, improves them based on feedback, and automatically cleans up unused items.

## Key Features

- **Pattern Learning**: Detects repeated work patterns and automatically creates skills
- **Hub Reference**: References verified GitHub skill sources to generate high-quality skills
- **Feedback-based Enhancement**: Auto-improves skills based on user feedback
- **Auto Cleanup (GC)**: Periodically analyzes and cleans up unused skills
- **Cross-platform**: Windows, Linux, macOS support

## Installation

```bash
# 1. Add marketplace
/plugin marketplace add kimchi8301/glowbie

# 2. Install plugin
/plugin install glowbie@kimchi8301-glowbie

# 3. Initialize
/glowbie-init
```

## Usage

### Initialize

```bash
/glowbie-init          # Default initialization
/glowbie-init --force  # Overwrite existing settings
```

Files created during initialization:
- `.claude/glowbie/registry.json` - Skill metadata storage
- `.claude/glowbie/hub.json` - Reference hub source list
- `.claude/glowbie/CLAUDE-glowbie.md` - Orchestrator instructions
- `CLAUDE.md` - Project guide (auto-generated if not exists)

### Check Status

```bash
/glowbie-status        # Basic status
/glowbie-status -v     # Detailed status (all skills list)
```

### Hub Management

```bash
/glowbie-hub status                    # View hub status
/glowbie-hub update                    # Force update remote hub
/glowbie-hub local-add owner/repo      # Add source to local hub
/glowbie-hub local-remove owner/repo   # Remove source from local hub
```

## How It Works

### Auto Skill Generation

1. Pattern detected when same type of work repeats 3+ times
2. Category matching from `hub.json`
3. Creates custom skill referencing matched GitHub source
4. Saves to `.claude/skills/{name}/SKILL.md`

### Feedback-based Enhancement

Feedback detection triggers:
- "That's wrong", "incorrect" → Negative feedback
- "Good", "perfect" → Positive feedback
- Same task re-requested → Needs improvement

When feedback is detected, skills are auto-patched and version is incremented.

### Auto Cleanup (GC)

GC analysis runs every 50 invocations:
- Usage count < 3
- Unused for 50+ invocations
- Score < 2.5
- Not pinned

Skills meeting all criteria are suggested for deletion.
**Actual deletion only proceeds after user confirmation.**

## Directory Structure

```
project/
├── CLAUDE.md                         # Project guide
└── .claude/
    ├── skills/                       # Skill storage (hot reload)
    │   ├── python-debugger/
    │   │   └── SKILL.md
    │   └── csv-transformer/
    │       └── SKILL.md
    └── glowbie/                      # Metadata
        ├── registry.json             # Skill metadata (~700 tokens)
        ├── hub.json                  # Reference hub (~200 tokens)
        ├── hub.local.json            # User custom sources
        ├── CLAUDE-glowbie.md         # Orchestrator instructions
        ├── gc-result.json            # GC analysis results
        └── logs/
            ├── feedback.jsonl        # Feedback log
            └── errors.jsonl          # Error log
```

## Hub Sources

Default hub sources:

| Category | Source | Description |
|----------|--------|-------------|
| general | anthropics/skills | Anthropic official skills |
| frontend | vercel-labs/agent-skills | React/Next.js best practices (40+ rules) |
| infra | cloudflare/skills | Workers, Agents SDK, Developer Platform |
| monitoring | getsentry/skills | Sentry team development skills |
| security | trailofbits/skills | Security research, vulnerability detection |
| db | supabase/agent-skills | PostgreSQL, Supabase best practices |
| mobile | expo/skills | React Native, Expo, EAS |
| ml | huggingface/skills | ML/AI workflows, model training |

### Catalogs (Discovery)

| Source | Description |
|--------|-------------|
| VoltAgent/awesome-agent-skills | 200+ skills from official teams and community |
| VoltAgent/awesome-claude-code-subagents | 100+ specialized subagents |
| travisvn/awesome-claude-skills | Curated Claude skills list |

### Adding Local Hub

You can add team internal skill repositories:

```bash
/glowbie-hub local-add my-org/internal-skills
```

Local hub takes priority over global hub.

## Context Cost

| File | Tokens |
|------|--------|
| registry.json (30 skills) | ~700 |
| CLAUDE-glowbie.md | ~200 |
| **Always loaded total** | **~900** |

hub.json, feedback.jsonl are loaded only when needed.

## Constraints

### Hot Reload

| Item | Hot Reload |
|------|------------|
| Skills (`.claude/skills/`) | ✅ Supported |
| Agents (`.claude/agents/`) | ❌ Restart required |
| Slash commands (`.claude/commands/`) | ❌ Restart required |

### Runtime Environment

| Environment | Suitability |
|-------------|-------------|
| Claude Code (CLI) | ★★★★★ |
| Claude.ai (web) | ★★☆☆☆ |
| API | ★★★☆☆ |

## Requirements

- Claude Code 2.1+
- Node.js (for hooks execution)
- jq (for bash scripts, optional)

## License

MIT

## Contributing

Issues and PRs are welcome.
