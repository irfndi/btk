---- MODULE ProxyCacheStateMachine ----
EXTENDS Naturals

\* Bounded model of the prompt-cache-safe proxy session.
\* A transcript has at most 4 messages. `boundary` is the last stable cache
\* boundary: everything at index <= boundary is provider-cached, everything
\* after it is dirty and may be compacted, pruned or rewritten.
\* The invariant says the cached prefix equals the snapshot the provider holds.
\* Edits are only enabled on the dirty suffix; `UnsafePrefixEdit` is deliberately
\* absent (it is the action the proxy must never take).

Messages == 0..3
Slots == 1..4
Budget == 3
WarnAt == 2

VARIABLES n, msgs, boundary, cached, spent

Init == /\ n = 0
        /\ msgs = [i \in Slots |-> 0]
        /\ boundary = 0
        /\ cached = [i \in Slots |-> 0]
        /\ spent = 0

\* New output appends to the dirty suffix only.
Append == /\ n < 4
          /\ \E m \in Messages :
               /\ msgs' = [msgs EXCEPT ![n + 1] = m]
               /\ n' = n + 1
               /\ UNCHANGED boundary
               /\ UNCHANGED cached
               /\ UNCHANGED spent

\* Compaction rewrites every dirty message and leaves the prefix alone.
Compact == /\ boundary < n
           /\ msgs' = [i \in Slots |-> IF (i > boundary /\ i <= n) THEN 0 ELSE msgs[i]]
           /\ UNCHANGED n
           /\ UNCHANGED boundary
           /\ UNCHANGED cached
           /\ UNCHANGED spent

\* Editing a single dirty message.
EditDirty == /\ boundary < n
             /\ \E k \in Slots :
                  \E v \in Messages :
                   /\ k > boundary
                   /\ k <= n
                   /\ msgs' = [msgs EXCEPT ![k] = v]
                   /\ UNCHANGED n
                   /\ UNCHANGED boundary
                   /\ UNCHANGED cached
                   /\ UNCHANGED spent

\* The boundary advances only by snapshotting the message it covers.
Advance == /\ boundary < n
           /\ boundary' = boundary + 1
           /\ cached' = [cached EXCEPT ![boundary + 1] = msgs[boundary + 1]]
           /\ UNCHANGED n
           /\ UNCHANGED msgs
           /\ UNCHANGED spent

\* Provider-reported usage advances the session budget one unit at a time.
SpendTokens == /\ spent < Budget
               /\ spent' = spent + 1
               /\ UNCHANGED n
               /\ UNCHANGED msgs
               /\ UNCHANGED boundary
               /\ UNCHANGED cached

\* Warn-band budget policy: tighten pruning on the dirty suffix only.
Tighten == /\ spent >= WarnAt
            /\ boundary < n
            /\ msgs' = [i \in Slots |-> IF (i > boundary /\ i <= n) THEN 0 ELSE msgs[i]]
            /\ UNCHANGED n
            /\ UNCHANGED boundary
            /\ UNCHANGED cached
            /\ UNCHANGED spent

\* Hard budget policy: refuse the request, mutating nothing.
Refuse == /\ spent >= Budget
           /\ UNCHANGED n
           /\ UNCHANGED msgs
           /\ UNCHANGED boundary
           /\ UNCHANGED cached
           /\ UNCHANGED spent

Next == Append \/ Compact \/ EditDirty \/ Advance \/ SpendTokens \/ Tighten \/ Refuse

CachePrefixIntact == \A i \in Slots : (i <= boundary) => (msgs[i] = cached[i])
BoundaryBound == boundary <= n /\ n <= 4
SanityViolated == boundary <= 1
