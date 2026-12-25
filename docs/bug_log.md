# Bug log / revision traceability

| ID | Finding | Correction | Status |
|---|---|---|---|
| 001 | Fixed A-first fairness assertion lacked a policy oracle | Completion-based reference scoreboard; exact one-service-per-junction check; separate 101 alternating contention decisions | Source changed; fresh simulation pending |
| 002 | Folder names had spaces and did not match run script | Standardized rtl, tb, sim and docs; preserved original RTL and planning diagram | Source/layout corrected |
| 003 | Report cited absent transcript and screenshots | Scripts capture real transcripts and WLF/VCD; evidence checklist and CI added | Fresh ModelSim evidence pending |
| 004 | Final max-density assertion checked B before its own green entry | Wait for B's NS start before checking its sampled density and limit | Source changed; simulation pending |
| 005 | Test failure used normal finish, obscuring automated failure | Fatal failure exits, explicit pass flag, stronger fairness and coverage counts | Source changed; simulation pending |
