# Mapping to AI Fluency Level 4

Level 4 is not "I used an AI". It is evidence that you can **direct, review,
and constrain** an assistant around a risky artifact.

| Fluency expectation | Artifact in this repo |
| --- | --- |
| Safe handling of untrusted input | `AGENTS.md`, skill hard rules, inspect scripts refuse extract |
| Isolation before execution | `isolation/*` adapters |
| Static review before dynamic review | `03-sast.md` then `04-runtime.md` |
| Honest limitations | `06-limitations.md` |
| Reproducible commands | `scripts/inspect.sh`, `isolation/podman/run-inspect.sh` |
| Human override | Reflection in `07-reflection.md` |
| Attribution / provenance | `AUTHORS`, `NOTICE`, `00-provenance.md` |

The assessor still has to **run** the adapters on a host that has Podman or a
VM and paste real hashes. Templates alone are not evidence.
