# GAMEHUB Supabase Bootstrap Security Review

Reviewed: `supabase/bootstrap_gamehub.sql`

## Findings

| Severity | Location | Finding | Confidence |
|---|---|---|---:|
| Medium | `supabase/bootstrap_gamehub.sql:132-135, 375-377, 478-486` | Any active authenticated user can insert repeated download records for any game. The public aggregate counts all rows, so client-submitted records can inflate download totals. | 10/10 |
| Medium | `supabase/bootstrap_gamehub.sql:153-156, 372-373, 492-499` | All settings rows are readable by anonymous users. A secret or private value added to this table later would be exposed through the public API. | 8/10 |

## Additional checks

- New profiles default to the `user` role. The reviewed script does not provide an ordinary-user path to self-promote; a controlled project-owner bootstrap is still needed for the first admin.
- Public downloads from the `game-files` bucket are intentional in the reviewed design. Anyone with access to the public bucket can download its objects.
- The review was read-only. No SQL was run against Supabase and no deployment was performed.

## Recommended remediation

1. Make download counts originate from a trusted server-side flow, or add server-controlled validation and deduplication; do not treat client-submitted rows as verified downloads.
2. Keep public settings separate from private configuration. Restrict any private settings to administrators and never store credentials in a public table.
3. Bootstrap the first admin through a project-owner-controlled step that selects a specific existing Auth user; do not expose a self-service promotion function.
