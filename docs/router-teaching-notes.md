# Teaching notes: Glob.AI auto-router vs Coda

Two layers, easy to confuse.

## Layer A — Coda (client)

Coda chooses:

- active profile (`~/.coda/config.json`)
- model **ID** on that profile (here: `glob-ai-router/auto-router`)
- which tools, skills, and sub-agents to call
- `fast` / `smart` / `deep` **only for sub-agents**
- fallback provider after repeated failure

Coda does **not** locally pick Claude vs GPT vs Gemini when the model ID is
the router.

## Layer B — Glob.AI gateway (server)

`glob-ai-router/auto-router` is a **virtual model ID**. The gateway selects a
concrete upstream model. This repository does not contain that policy, and
the client session does not see the chosen model unless the gateway returns
routing metadata.

## What not to claim in an evidence pack

- Do not name a concrete vendor model "because it felt like X".
- Do not paste org/project UUIDs or OAuth tokens from `config.json`.
- Do say: "session model ID = `glob-ai-router/auto-router` (gateway)".
