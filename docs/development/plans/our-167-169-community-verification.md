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

## OUR-168 - Resolve reports, appeals and listings under review

Migration: `docs/sql/2026-11-30_business_report_moderation.sql`. Test (rolls
back): `docs/sql/tests/2026-11-30_business_report_moderation_test.sql`.

- `list_report_cases()` (reviewers only) returns hidden listings (`under_review`)
  and approved listings with open reports that do not hide, grouped by business
  with reasons, notes and the number of distinct reporters. Appealed cases come
  first.
- `resolve_business_reports(business, decision, reason)` (reviewers only, never
  on their own business). `dismiss`: an `under_review` listing returns to
  `approved`, its open reports become `dismissed` and the trust rule is
  re-evaluated (history is kept; `published_at` is untouched). `uphold`: the
  listing is `withdrawn` with a mandatory reason stored in
  `businesses.rejection_reason` (the owner sees it) and the reports become
  `upheld`. Both fill `resolved_at` / `resolved_by`. Status changes are logged by
  the existing trigger; a dismissal that does not change status logs
  `reports_dismissed`.
- Appeals: `appeal_business_review(business)` (owner, only while `under_review`)
  sets `appeal_requested_at` once per hidden situation (the trigger
  `zz_businesses_reset_appeal` clears it when the listing leaves `under_review`)
  and logs `appeal`. The case jumps to the front of the queue with a visible mark.
- `get_business_open_report_summary(business)` (owner) gives open reports per
  reason; the panel shows them as counts (no identities, no notes). A reviewer
  corrects or removes a listing through "Confirmar y retirar"; the owner corrects
  the data after reading the notice.
- Client: "Reportes" tab (replaces the old "En revisión" tab) with
  `ReportCaseCard` and `runReportCaseResolution`; owner panel shows the hidden
  state, the reasons, "Pedir revisión" and, once asked, the appeal status.

## OUR-169 - Abuse detection, internal reputation and metrics

Migration: `docs/sql/2026-11-30_business_abuse_detection.sql`. Test (rolls
back): `docs/sql/tests/2026-11-30_business_abuse_detection_test.sql`.

- Vote rings. After each counted `yes` answer the owner's approved listings are
  checked by `private.evaluate_vote_ring`. A listing with at least
  `ring_min_confirmations` (5) counted `yes` answers is paused
  (`verification_paused = true`, mark removed), a row is added to
  `business_abuse_flags` and the pause is logged (`system`,
  `verification_paused`) when at least `velocity_limit` (60) % of those answers
  - `burst`: arrived inside `velocity_window` (10 minutes), or
  - `same_period`: come from accounts created inside `ring_same_period` (24 h), or
  - `owner_group`: come from accounts (at least `ring_shared_accounts`, 3) that
    also confirmed another listing of the same owner.
  Only answers newer than the last resolved flag count, so a released listing is
  not flagged again for the same answers. The check also runs on sibling listings
  of the owner because a new answer can complete a group.
- Moderation: `resolve_abuse_flag(flag, release)` (reviewers, not on their own
  business) releases or keeps the pause; both decisions are logged
  (`pause_released`, `pause_kept`). Open flags appear in the "Reportes" tab
  (`list_report_cases` returns them) with "Liberar pausa" / "Mantener pausa".
- Internal reputation: `private.reporter_discounted(user)` is true for an account
  with at least `reporter_discard_limit` (3) dismissed reports and none upheld.
  `evaluate_report_hiding` ignores those reporters for the automatic threshold.
  Nothing about it reaches a client; one upheld report clears it.
- Metrics (read only, reviewers): `select public.get_trust_metrics();` returns
  `avg_seconds_to_publish`, `pending_rate_pct`, `answers_total`,
  `listings_with_answer_pct` (the app does not record sheet views, so the answer
  rate is measured per listing), `verified_30d_pct`, `reports_per_100_listings`,
  `report_confirmation_rate_pct`, hidden / restored totals with
  `false_positive_pct`, and `cases_per_week` (reviewer log rows, last 8 weeks).
- Tuning: every threshold is a column of `private.trust_settings`; change it in
  the Supabase dashboard, no migration or release needed.

## Decisions on the open questions of the plan

1. Guests do not see the question (it needs an account to be stored), and the
   sheet offers no sign-in shortcut for now.
2. Thresholds stay at 5 confirmations / 7 days / 3 reporters for the pilot; adjust
   them with `get_trust_metrics()` once there is traffic.
3. Existing catalog: `published_at = created_at`; no "Nuevo" label after 14 days,
   judged by the same rule.
4. The mark shows in the sheet and the owner panel, not on map markers.
5. The owner is told through the panel only (hidden state, reasons, open-report
   counts); no push or email in this stage.
6. Accounts newer than `voter_min_age` (3 days) can answer and report but do not
   count; creating a listing is governed by OUR-164.

## Version 0.7.0 text (Spanish)

> Publica tu negocio al instante: ya no esperas una aprobación previa. La
> comunidad confirma los negocios con la pregunta «¿Conoces este negocio?» y los
> que reúnen suficientes confirmaciones reciben una palomita. Puedes reportar
> negocios y, si ocultan el tuyo por error, pedir una revisión desde tu panel.

## Ajustes tras la primera ronda de pruebas (migración 2026-12-01)

Migración: `docs/sql/2026-12-01_business_appeal_open_reports.sql`. Test (con
rollback): `docs/sql/tests/2026-12-01_business_appeal_open_reports_test.sql`.

- La insignia de verificado es un sello azul (`businessVerifiedColor`, 24 px) a la
  **izquierda** del nombre, en la ficha y en el panel. Al tocarla, el diálogo solo
  muestra la insignia junto a «Negocio verificado» y la frase «La existencia de
  este negocio ha sido confirmada por varias personas de la comunidad.».
- La tarjeta de progreso del dueño tiene una barra para las confirmaciones y otra
  para los días («3 de 7 días»), en el mismo recuadro. `get_business_verification_progress`
  devuelve `window_days`; la barra de días desaparece cuando ya no faltan días.
- El dueño puede pedir revisión también en un negocio publicado con reportes
  abiertos (antes solo oculto): `appeal_business_review` acepta `under_review` o
  `approved` con reportes abiertos y registra `appeal` con `from = to = status`.
  La apelación se limpia al resolver los reportes o al salir de
  `approved` / `under_review`. El botón vive en el aviso «Reportes por revisar».
- Pedir publicación (`Solicitar publicación`) sigue siendo solo para negocios
  rechazados o retirados.

Segunda ronda de pruebas: el diálogo de la insignia vuelve a tener el botón
«Entendido». En la ficha del negocio, «Compartir» pasó al menú de los tres puntos
(que ahora siempre aparece; «Reportar negocio» sigue solo para visitantes con
sesión que no son el dueño). Las opciones del menú y los motivos del reporte usan
`OurnegoBrickGroup` (`lib/shared/widgets/ournego_brick_group.dart`), la misma
distribución en «ladrillos» del diálogo de ajustes; el motivo elegido se tiñe y
lleva una palomita.
