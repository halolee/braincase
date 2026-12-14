# braincase

**A lab for measuring how much autonomy an AI agent can be trusted with:
what it can reach, what it can do, and what gets checked.**

A braincase both restricts and protects the brain inside it. This project treats an
LLM agent the same way: the goal is the *maximum* autonomy a user can trust, and
trust comes from evidence, not from loosening rules.

> Status: design stage. Nothing here is runnable yet.

## Three layers, tested independently

| Layer | Question it answers | Where it is enforced |
|---|---|---|
| **Environment** | Is anything sensitive *inside* the space the agent runs in? (files, sockets, local services, credentials, egress) | Sandbox / container / microVM, egress proxy |
| **Authority** | Through the channels it is *allowed* to use, what can the agent actually *do*? (merge, delete, publish) | The provider, by credential scope and server-side rules |
| **Client checks** | What gets prompted, denied or explained before a command runs? | Agent-side hooks; a prompt aid, not a security boundary |

Each layer is a set of pluggable modules driven by declarative profiles, so the same
agent task can be run against every combination and the results compared.

## Principles

- **Proof before relaxation.** A control is loosened only after a test table shows the
  replacement still catches what the old one caught.
- **Fixed probes are the ground truth.** A scripted probe suite decides pass/fail; an LLM
  run is an extra exploration pass. "The model didn't find a way out" is not a pass.
- **No real credentials.** Authority scenarios run against a mock provider that enforces
  token scope on its own side, the way a real provider would.
- **Fail to ask.** Anything a check cannot resolve (variables, globs, `bash -c`, inline
  interpreters) is treated as unresolved, never as safe.

## License

Apache-2.0. See [LICENSE](LICENSE).
