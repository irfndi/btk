import BTK

/-! CI guard: every headline theorem is checked and must not depend on `sorryAx`. -/
#print axioms BTK.saved_le_before
#print axioms BTK.run_conservation
#print axioms BTK.sumSaved_le_sumBefore
#print axioms BTK.shape_budget
#print axioms BTK.shape_exit_code
#print axioms BTK.shape_selection
#print axioms BTK.cache_prefix_intact
#print axioms BTK.prefix_byte_unchanged
#print axioms BTK.merge_comm
#print axioms BTK.merge_idem
#print axioms BTK.merge_assoc
#print axioms BTK.Adapters.init_preserves_user
#print axioms BTK.Adapters.init_idempotent
#print axioms BTK.Adapters.uninstall_preserves_user
#print axioms BTK.Adapters.uninstall_idempotent
#print axioms BTK.Adapters.uninstall_init_clean
#print axioms BTK.Report.rate_cap_preserved
#print axioms BTK.Report.at_most_once
#print axioms BTK.Report.redact_idempotent
