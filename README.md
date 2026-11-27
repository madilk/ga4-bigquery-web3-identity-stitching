# GA4 BigQuery Identity Stitching for Web3: Merge Anonymous Client IDs with Wallet Addresses

> **Full write-up:** [GA4 BigQuery Identity Stitching: The Definitive Guide to Unlocking Real Web3 User Counting](https://www.scalolabs.com/blog/big-query/ga4-bigquery-user-identity-stitching-web3-dapps)

## What this does

In Web3, one person can browse your dApp on a laptop (`user_pseudo_id` A), switch to a phone (`user_pseudo_id` B) and finally connect a wallet (`hashed_wallet_id`). Without stitching, analytics reports two users. This query merges anonymous "guest" activity with authenticated wallet activity in the GA4 BigQuery export so you count one human with multiple touchpoints.

The hierarchy of identity:

1. **Primary ID:** `hashed_wallet_id`, if the user connected a wallet at any point.
2. **Secondary ID:** `user_pseudo_id`, if they stayed a guest.

How [`sql/unique_users_stitched.sql`](sql/unique_users_stitched.sql) does it:

- `MAX(...) OVER(PARTITION BY user_pseudo_id)` looks across the user's entire history and back-fills the wallet id onto all of that user's earlier anonymous events.
- `COALESCE(...)` keeps the wallet id and falls back to `user_pseudo_id` when no wallet was ever connected.
- Sessions are counted as `user_pseudo_id` concatenated with `ga_session_id`, because `ga_session_id` is only a Unix timestamp of session start and is not globally unique.

## Business use case for marketers

Accurate unique-user counts for dApp funnels and campaigns, including past data when you did not enable `user_id` in GA4. If you can enable `user_id`, the post recommends adding it along with the hashed wallet id in GTM (Google Tag > Configuration Settings variable), plus as event parameters as a backup, then verifying in GA4 DebugView.

FAQ answers from the post: BigQuery counts differ from the GA4 UI because BigQuery has raw events while the UI uses modeled data and Reporting Identity thresholds; a user-scoped dimension stays attached to a user's future events, which is what makes identity resolution possible.

## Setup

1. Link GA4 to BigQuery (daily export).
2. Send `hashed_wallet_id` to GA4 as a user property. The companion repo [n8n-web3-wallet-balance-ga4-bigquery](https://github.com/madilk/n8n-web3-wallet-balance-ga4-bigquery) shows how to hash wallet ids with GTM and n8n before sending to GA4/BigQuery.
3. In [`sql/unique_users_stitched.sql`](sql/unique_users_stitched.sql) replace `` `your-project.analytics_XXXXXXXXX.events_*` `` with your GA4 export dataset and set the `_TABLE_SUFFIX` date range.

A trigger event such as a `wallet_connect` DataLayer event is a prerequisite for user tracking.

## Required keys

No API keys. Needs a GA4 property exporting to BigQuery.

## Files

| File | Source |
|---|---|
| `sql/unique_users_stitched.sql` | Verbatim query from the post. Only the table path was replaced with a placeholder (the post used a Scalo Labs test export). |

## Author

Built by [Adil Khan](https://www.scalolabs.com) at [Scalo Labs](https://www.scalolabs.com) · [LinkedIn](https://www.linkedin.com/in/madilkhan) · [All write-ups](https://www.scalolabs.com/blog)

Questions or improvements? Open an issue.

## License

MIT. See [LICENSE](LICENSE).
