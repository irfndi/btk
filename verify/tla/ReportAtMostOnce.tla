---- MODULE ReportAtMostOnce ----
EXTENDS Naturals

\* Bounded model of the auto-issue reporter: one fingerprint per issue file,
\* a per-window rate limit, and a marker that records intent before the network
\* call. A retry is only possible from `"open"`, and an ambiguous timeout moves
\* the marker to `"sent"` (fail-safe: never resend), so each fingerprint creates
\* at most one issue. `attempts` may exceed one only through a definite failure
\* (`Lost`), which never created an issue.

Fingerprints == {"f1", "f2"}
MaxBudget == 2

VARIABLES marker, created, attempts, budget, sentInWindow

Init == /\ marker = [f \in Fingerprints |-> "open"]
        /\ created = [f \in Fingerprints |-> 0]
        /\ attempts = [f \in Fingerprints |-> 0]
        /\ budget = MaxBudget
        /\ sentInWindow = 0

Send(f) == /\ f \in Fingerprints
           /\ marker[f] = "open"
           /\ budget > 0
           /\ marker' = [marker EXCEPT ![f] = "inflight"]
           /\ attempts' = [attempts EXCEPT ![f] = attempts[f] + 1]
           /\ budget' = budget - 1
           /\ sentInWindow' = sentInWindow + 1
           /\ UNCHANGED created

Created(f) == /\ f \in Fingerprints
              /\ marker[f] = "inflight"
              /\ marker' = [marker EXCEPT ![f] = "sent"]
              /\ created' = [created EXCEPT ![f] = created[f] + 1]
              /\ UNCHANGED attempts
              /\ UNCHANGED budget
              /\ UNCHANGED sentInWindow

Lost(f) == /\ f \in Fingerprints
           /\ marker[f] = "inflight"
           /\ marker' = [marker EXCEPT ![f] = "open"]
           /\ UNCHANGED created
           /\ UNCHANGED attempts
           /\ UNCHANGED budget
           /\ UNCHANGED sentInWindow

Timeout(f) == /\ f \in Fingerprints
              /\ marker[f] = "inflight"
              /\ marker' = [marker EXCEPT ![f] = "sent"]
              /\ UNCHANGED created
              /\ UNCHANGED attempts
              /\ UNCHANGED budget
              /\ UNCHANGED sentInWindow

ResetWindow == /\ \A f \in Fingerprints : marker[f] /= "inflight"
              /\ budget' = MaxBudget
              /\ sentInWindow' = 0
              /\ UNCHANGED marker
              /\ UNCHANGED created
              /\ UNCHANGED attempts

Next == \E f \in Fingerprints : (Send(f) \/ Created(f) \/ Lost(f) \/ Timeout(f)) \/ ResetWindow

NoDuplicateIssue == \A f \in Fingerprints : created[f] <= 1
WithinRateLimit == sentInWindow <= MaxBudget /\ budget >= 0
SanityViolated == \A f \in Fingerprints : created[f] = 0
