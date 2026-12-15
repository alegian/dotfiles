---
model: openai/gpt-6.1-sol
---

review current diff for clean code. things to look out for: useless comments, effects that can be achieved with action-based event handlers, 1-time-used types that can be inlined, useless exports, duplicated code, guards that are not needed or duplicated, type casts and type assertions, should-be-constants. for bad variable names, you can report them, but i will have to approve them before application. its important the functionality stays exactly the same.
