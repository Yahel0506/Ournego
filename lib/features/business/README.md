# Business feature

## Responsibility and dependencies

Business registration, editing and the owner panel use Supabase businesses,
hours and `businesses_pictures` storage, LocationIQ and the auth session.
`BusinessRepository`, `RegisterBusinessUsecase`, the owner providers and
`BusinessPanelReviewStatusCard` implement these flows.

## Publication and review

`submit_business_listing` validates the profile, data, owned image, hours and
limits, then applies automatic filters. A clean submission becomes `approved`
and public immediately with `published_at`; a doubtful submission becomes
`pending`, hidden from the public and accompanied by a reason code. A direct
legacy insert remains pending and cannot self-publish. Only active `approved`
rows and their public child rows are visible publicly.

The five statuses are `pending` (awaiting review), `approved` (published),
`rejected` (correctable), `withdrawn` (hidden) and `under_review` (hidden
for community review). The owner can edit a rejection and resubmit to pending;
a reviewer can approve or reject it. Owners can withdraw and resubmit except
that an owner cannot withdraw while `under_review`. Reviewer withdrawals show
the reason and date. Clean edits to a published listing stay public; a filter
may instead send it to pending. Changes to name, category, address or position
clear `verified_at`; contact-only edits do not. Verification is distinct from
publication: `verified_at` and `verification_paused` are protected metadata,
not proof that a voting workflow is already implemented.

Historical approved listings remain visible without a new photo; new
submissions and image changes require a valid owned image. The authoritative
server rules are in `docs/sql/2026-11-19_business_under_review_status.sql`
and `docs/sql/2026-11-19_business_trust_submission.sql`, after the earlier
review migrations. Tests are in `docs/sql/tests/`.

## Community confirmation

A signed-in user who is not the owner answers "¿Conoces este negocio?" from a
card in the map sheet (`BusinessConfirmationCardWidget`). Answers go through
`submit_business_confirmation`; the server decides if they count and the card
disappears once a row exists. See
`docs/development/plans/our-165-community-confirmation.md`.

## Reports

"More" button in the map sheet (`BusinessReportMenuButtonWidget`, hidden for
guests and the owner) opens a menu with "Reportar negocio" and then a reasons
dialog (`BusinessReportDialogWidget`). Reports go through
`submit_business_report`; the server decides if they count and when enough of
them hide a listing. See `docs/development/plans/our-166-reports.md`.

## Photos

Every photo (cover on submit, gallery additions) is compressed to WebP by
`ImageCompressionService` (`ImageCompressionProfile.business`) and stored as
`businesses_pictures/<businessId>/<uuid>.webp` (`StoragePaths`). A photo is
removed from Storage when it is deleted from the gallery or when the row write
that should reference it fails. Photos uploaded before WebP keep their old
names and URLs; they are still served and removed through the URL. See
`docs/development/features/image-uploads.md`.

## Routes

`BusinessRoutes.panel` (shell), `BusinessRoutes.register` and
`BusinessRoutes.form`. Moderation is owned by `lib/features/moderation`.

## Community verification mark (OUR-167)

`BusinessVerifiedMark`, `BusinessNewLabel` and `BusinessVerificationProgressCard` render the server-decided mark, the "Nuevo" label (published < 14 days ago and unverified) and the owner's aggregate progress. Rule and decisions: `docs/development/plans/our-167-169-community-verification.md`.

## Hidden listings and appeals (OUR-168)

The owner panel shows the `under_review` state with the reasons of the reports and a "Pedir revisión" button (`appeal_business_review`, one per hidden situation). Open reports that do not hide are shown as counts by reason (`BusinessOpenReportsNotice`).

## Abuse protection (OUR-169)

The server pauses verification of a listing when its confirmations look like a vote ring and ignores reporters with a bad record for the automatic hiding. None of this is visible in the client; see the plan doc.
