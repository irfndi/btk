---- MODULE StoreConcurrency ----
EXTENDS Naturals

\* Bounded model of two concurrent writers to the session store.
\* Each writer reads the current value and version, then attempts an optimistic
\* write (compare-and-swap on the version). A stale writer is sent back to read
\* again instead of overwriting, so when both writers finish every update is
\* retained (`NoLostUpdate`) and the version tracks the value (`NoTornVersion`).

Writers == {"a", "b"}

VARIABLES memory, version, readVal, readVer, pc

Init == /\ memory = 0
        /\ version = 0
        /\ readVal = [w \in Writers |-> 0]
        /\ readVer = [w \in Writers |-> 0]
        /\ pc = [w \in Writers |-> "read"]

Read(w) == /\ w \in Writers
           /\ pc[w] = "read"
           /\ readVal' = [readVal EXCEPT ![w] = memory]
           /\ readVer' = [readVer EXCEPT ![w] = version]
           /\ pc' = [pc EXCEPT ![w] = "write"]
           /\ UNCHANGED memory
           /\ UNCHANGED version

WriteFresh(w) == /\ w \in Writers
                 /\ pc[w] = "write"
                 /\ readVer[w] = version
                 /\ memory' = readVal[w] + 1
                 /\ version' = version + 1
                 /\ pc' = [pc EXCEPT ![w] = "done"]
                 /\ UNCHANGED readVal
                 /\ UNCHANGED readVer

WriteStale(w) == /\ w \in Writers
                 /\ pc[w] = "write"
                 /\ readVer[w] /= version
                 /\ pc' = [pc EXCEPT ![w] = "read"]
                 /\ UNCHANGED memory
                 /\ UNCHANGED version
                 /\ UNCHANGED readVal
                 /\ UNCHANGED readVer

Next == (\E w \in Writers : Read(w)) \/
        (\E w \in Writers : WriteFresh(w)) \/
        (\E w \in Writers : WriteStale(w))

NoLostUpdate == (pc["a"] = "done" /\ pc["b"] = "done") => (memory = 2)
NoTornVersion == version = memory
SanityViolated == memory <= 1
