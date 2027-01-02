---- MODULE AdapterInstallUninstall ----
EXTENDS Naturals

\* Commands on separate harness configs can interleave. Each transition
\* represents a whole hook-list rewrite, not concurrent filesystem writes
\* to the same config. User hook lists are opaque values.
Harnesses == {"claude", "codex"}
OriginalUserHooks == [h \in Harnesses |-> IF h = "claude" THEN "a,b" ELSE "c"]

VARIABLES userHooks, btkHooks

Init == /\ userHooks = OriginalUserHooks
        /\ btkHooks = [h \in Harnesses |-> IF h = "claude" THEN 1 ELSE 0]

Rewrite(h, n) == /\ btkHooks' = [btkHooks EXCEPT ![h] = n]
                 /\ UNCHANGED userHooks

\* Keep the nondeterministic choice outside the quantifier (see checker notes).
Next == (\E h \in Harnesses : Rewrite(h, 1)) \/
        (\E h \in Harnesses : Rewrite(h, 0))

UserHooksPreserved == userHooks = OriginalUserHooks
BtkHookBounded == \A h \in Harnesses : btkHooks[h] \in 0..1
SanityViolated == ~(btkHooks["claude"] = 0 /\ btkHooks["codex"] = 1)
====
