---- MODULE LedgerCrashRecovery ----
EXTENDS Naturals

\* Bounded model of the local token ledger across crash and restart.
\* A shaping event is staged (`Begin`), committed atomically (`Commit`), or
\* dropped by a crash (`Crash`). The durable ledger only moves on `Commit`,
\* so a crash can lose an uncommitted event but never double count one, and
\* conservation (`saved = sumBefore - sumAfter`) holds in every reachable state.

MaxTokens == 3

VARIABLES saved, sumBefore, sumAfter, pending, pBefore, pAfter, committed

Init == /\ saved = 0
        /\ sumBefore = 0
        /\ sumAfter = 0
        /\ pending = FALSE
        /\ pBefore = 0
        /\ pAfter = 0
        /\ committed = 0

\* An event is staged with 0 <= after <= before. At most two events are
\* committed in the bounded model, which keeps the state space finite.
Begin == /\ ~pending
         /\ committed < 2
         /\ \E b \in 0..MaxTokens :
              \E a \in 0..MaxTokens :
               /\ a <= b
               /\ pending' = TRUE
               /\ pBefore' = b
               /\ pAfter' = a
               /\ UNCHANGED saved
               /\ UNCHANGED sumBefore
               /\ UNCHANGED sumAfter
               /\ UNCHANGED committed

\* Committing writes the event's saved delta and its before/after totals once.
Commit == /\ pending
          /\ saved' = saved + (pBefore - pAfter)
          /\ sumBefore' = sumBefore + pBefore
          /\ sumAfter' = sumAfter + pAfter
          /\ pending' = FALSE
          /\ pBefore' = 0
          /\ pAfter' = 0
          /\ committed' = committed + 1

\* Crash with an event in flight: the uncommitted event is dropped.
Crash == /\ pending
         /\ pending' = FALSE
         /\ pBefore' = 0
         /\ pAfter' = 0
         /\ UNCHANGED saved
         /\ UNCHANGED sumBefore
         /\ UNCHANGED sumAfter
         /\ UNCHANGED committed

\* Crash while idle, or restart: the durable ledger is untouched.
CrashIdle == /\ ~pending
             /\ UNCHANGED saved
             /\ UNCHANGED sumBefore
             /\ UNCHANGED sumAfter
             /\ UNCHANGED pending
             /\ UNCHANGED pBefore
             /\ UNCHANGED pAfter
             /\ UNCHANGED committed

Next == Begin \/ Commit \/ Crash \/ CrashIdle

Conservation == (sumAfter <= sumBefore) /\ (saved = sumBefore - sumAfter)
PendingValid == pending => (pAfter <= pBefore)
SanityViolated == saved <= 1
