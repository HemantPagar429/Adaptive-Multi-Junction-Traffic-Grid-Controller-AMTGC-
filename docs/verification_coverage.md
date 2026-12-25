# Verification coverage matrix

| Scenario | Test/check | Revised-run result |
|---|---|---|
| Conflicting vehicle greens, pedestrian walk safety | Continuous integration assertions | Pending |
| Mutual exclusion and correct round-robin grants | Continuous reference scoreboard | Pending |
| Six density pairs and 4-cycle green wave | Directed integration checks | Pending |
| Maximum density | Both junctions at their own NS green start | Pending |
| Emergency from traffic and pedestrian phases | 17 directed checks | Pending |
| Reset during active traffic | Directed state/light assertions | Pending |
| 101 simultaneous request batches | Exact one service per junction, model-derived order | Pending |
| 101 alternating contention decisions | Dedicated ped_arbiter_tb | Pending |
| 500 randomized stimulus iterations | Integration activity, continuous assertions | Pending |

PASS requires both testbenches to succeed. Random stimulus uses a fixed seed;
simulator-specific random sequences may differ. Actual observed counts belong
in a fresh transcript, not in this matrix until validated.
