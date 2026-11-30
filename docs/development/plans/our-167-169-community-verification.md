# OUR-167 / OUR-168 / OUR-169 - Verification mark, moderation of reports and abuse

Phases F4, F6, F7 and F8 of the community verification plan. The database
decides; the client only shows the result.

## OUR-167 - Verification mark, "Nuevo" label and owner progress

Migration: `docs/sql/2026-11-30_business_verification.sql`. Test (rolls back):
`docs/sql/tests/2026-11-30_business_verification_test.sql`.

- `private.recompute_business_trust(business_id)` grants or clears
  `businesses.verified_at`. Rule, all values from `private.trust_settings`:
  `approved`, active and not `verification_paused`; at least
  `confirmation_days` counted `yes` answers from distinct accounts (the column
  name is historical: it is a number, 5); `confirmation_window` (7 days) since
  `published_at`; no open report of any reason; `no_exists` below
  `confirmation_ratio` (20 %) of counted `yes` + `no_exists` answers.
- It runs from triggers on `business_confirmations` (insert) and
  `business_reports` (insert, status change) and from pg_cron job
  `recompute-business-trust` every 30 minutes (time criterion).
- Grant and revocation write `business_review_log` rows with
  `actor_role = 'system'`, `from_status = to_status` and reason `verified` or
  `verification_revoked`. Leaving `approved` (hidden by reports, withdrawn)
  also clears the mark.
- The status guard `private.enforce_listing_trust` is patched in place (the
  migration edits its definition) so the database owner can change only
  `verified_at`, `verification_paused` and `appeal_requested_at` while the
  status stays the same. Owners and reviewers still cannot write them.
- `get_business_verification_progress(business_id)` (owner only) returns
  confirmations, required, days remaining and verified; no identities.
- Existing catalog decision: the seven listings approved before the community
  model had no `published_at`; the migration sets it from `created_at`. A listing
  published more than 14 days ago carries no "Nuevo" label, and all are judged
  by the same rule.
- Client: `BusinessVerifiedMark` (accessible text "Negocio confirmado por la
  comunidad", help dialog saying it does not prove ownership), `BusinessNewLabel`
  (neutral tone, `businessIsNew`: published less than 14 days ago and not
  verified), `BusinessVerificationProgressCard` in the owner panel
  ("3 de 5 confirmaciones · faltan 4 días"). The mark shows in the sheet header
  and the owner panel; map markers do not show it.
