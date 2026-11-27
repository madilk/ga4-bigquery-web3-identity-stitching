-- GA4 + BigQuery identity stitching: anonymous user_pseudo_id -> hashed wallet id.
-- Query is verbatim from the blog post:
-- https://www.scalolabs.com/blog/big-query/ga4-bigquery-user-identity-stitching-web3-dapps
--
-- Only change: the post's table path pointed at a Scalo Labs test GA4 export; it is
-- replaced here with a placeholder. Use your own project, GA4 export dataset and dates.
--
-- Prerequisite: hashed_wallet_id is already sent to GA4 as a user property
-- (see https://github.com/madilk/n8n-web3-wallet-balance-ga4-bigquery).
--
-- Logic: MAX() OVER(PARTITION BY user_pseudo_id) looks across the user's entire history.
-- If a wallet connection exists, it back-fills to all of that user's anonymous events.
-- COALESCE then prefers the wallet id and falls back to user_pseudo_id for pure guests.
-- ga_session_id is only a Unix timestamp of session start, so it is concatenated with
-- user_pseudo_id to make a globally unique session id.

SELECT
  actual_identity,
  COUNT(DISTINCT unique_session_id) AS total_sessions
FROM (
  SELECT
    user_pseudo_id,
    CONCAT(user_pseudo_id, CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS unique_session_id,
    MAX((SELECT value.string_value FROM UNNEST(user_properties) WHERE key = 'hashed_wallet_id')) OVER(PARTITION BY user_pseudo_id) as resolved_wallet,
    COALESCE(
      MAX((SELECT value.string_value FROM UNNEST(user_properties) WHERE key = 'hashed_wallet_id')) OVER(PARTITION BY user_pseudo_id),
      user_pseudo_id
    ) as actual_identity
  FROM
    `your-project.analytics_XXXXXXXXX.events_*`
  WHERE
    _TABLE_SUFFIX BETWEEN '20260316' AND '20260317'
)
GROUP BY 1
