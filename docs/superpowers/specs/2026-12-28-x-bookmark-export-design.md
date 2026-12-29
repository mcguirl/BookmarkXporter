# Bookmark Export Design

Date: 2026-12-28

## Goal

Build a personal native app that exports bookmarks from X accounts the owner controls. The app must be usable on macOS, iOS, Windows, and Omarchy Linux. It writes JSON, CSV, and HTML files that contain full post data and bookmark folders when the official X API returns them.

## Audience and scope

The app is for one person. That person may connect more than one X account they control. There is no public sign-up, no hosted multi-user service, and no support for exporting another person's bookmarks.

Out of scope:

- Scraping x.com or using browser session cookies
- Android
- A public web app
- Editing, deleting, or creating bookmarks
- Importing an X data archive

## Constraints

- Bookmarks are private. Every read uses a user-context OAuth 2.0 token for the signed-in account.
- The official bookmarks list is `GET /2/users/:id/bookmarks`. Folder list is `GET /2/users/:id/bookmarks/folders`. Folder contents is `GET /2/users/:id/bookmarks/folders/:folder_id`.
- The list endpoint pages with `max_results` up to 100 and `meta.next_token`. X documentation has described a cap of about 800 most recent bookmarks, and live results may return fewer.
- Folder endpoints have returned short pages and incomplete pagination. The app pages until `next_token` is absent, and it records whatever the API actually returns.
- A complete historical dump is not guaranteed. The app exports what the official API returns and warns when the result looks truncated.
- X API access is pay-per-use. Bookmark reads for the account that owns the developer app can qualify as Owned Reads at $0.001 per post. Other accounts the owner controls bill at the standard post-read rate, currently $0.005 per post, plus user reads when authors are expanded.
- The owner creates one X developer app of type Native App, enables OAuth 2.0, registers the callback URLs below, and buys API credits. The OAuth 2.0 Client ID is entered in the app. No client secret is stored in the app.

## Architecture

One Flutter project produces installable apps for macOS, iOS, Windows, and Linux. Omarchy is treated as a Linux desktop: the Linux build must run on Arch-based Omarchy with Hyprland.

The app is a public OAuth client. Sign-in opens the system browser. Tokens live in the platform secure store: Keychain on Apple platforms, Credential Manager on Windows, and libsecret on Linux.

There is no application server. The device talks to `https://api.x.com` directly.

Callback URLs, registered exactly on the X app:

- Desktop loopback, used by macOS, Windows, and Linux: `http://127.0.0.1:17823/callback`
- iOS app callback: `bookmarkexport://callback`

Desktop sign-in starts a loopback HTTP listener on port 17823, opens the system browser, and shuts the listener down after the callback or after two minutes. iOS sign-in uses `ASWebAuthenticationSession` and the custom scheme. If the X developer console rejects the custom scheme, iOS falls back to the same loopback URL and an in-app browser that can intercept `http://127.0.0.1:17823/callback`.

OAuth scopes: `tweet.read users.read bookmark.read offline.access`.

PKCE uses S256. Each sign-in generates a new verifier and `state`. The token exchange happens immediately after the callback. Access tokens last about two hours. The app refreshes with the stored refresh token.

## Screens

1. **Accounts.** Lists connected X accounts by display name and handle. Actions: add account, remove account, open export for an account.
2. **Export.** Shows the selected account, a start button, live progress, and the result summary, including any truncation or folder warnings.
3. **Files.** Lists completed exports and opens the containing folder, or on iOS presents the share sheet for the three files.
4. **Settings.** X Client ID, default export folder on desktop, and a short setup note for the X developer app and callback URLs.

## Data flow

1. User selects a connected account and starts an export.
2. App loads a valid access token, refreshing if needed.
3. App calls `GET /2/users/me` and requires the returned id to match the stored account id.
4. App pages `GET /2/users/:id/bookmarks` with `max_results=100` until `meta.next_token` is absent. Each request asks for post fields `created_at,author_id,conversation_id,lang,public_metrics,entities,attachments,note_tweet`, user fields `created_at,description,public_metrics,verified,username,name,profile_image_url`, media fields `type,url,preview_image_url,alt_text,width,height,variants`, and expansions `author_id,attachments.media_keys`.
5. App pages bookmark folders, then pages each folder's posts. Folder pages currently may cap at 20 items. Folder responses that contain only post IDs are hydrated with `GET /2/tweets` in batches of 100, using the same field and expansion set.
6. App merges posts by post id. A post that appears in the main list and in one or more folders is stored once, with every folder name attached.
7. App writes three files, then shows the result.

Main-list order is preserved: most recently bookmarked first. Folder-only posts follow, grouped by folder name, then by the order the folder endpoint returned them.

## Export files

File names use the account handle and the local date:

- `{handle}-bookmarks-YYYY-MM-DD.json`
- `{handle}-bookmarks-YYYY-MM-DD.csv`
- `{handle}-bookmarks-YYYY-MM-DD.html`

If those names already exist, the app appends `-2`, `-3`, and so on.

### JSON

The JSON file is the complete record:

```json
{
  "exported_at": "2026-12-28T23:14:00-05:00",
  "account": { "id": "123", "username": "example", "name": "Example" },
  "source": "x-api-v2",
  "warnings": [],
  "folders": [{ "id": "f1", "name": "Read later" }],
  "bookmarks": [
    {
      "id": "1799",
      "url": "https://x.com/i/status/1799",
      "text": "Post text",
      "created_at": "2026-01-02T03:04:05.000Z",
      "lang": "en",
      "author": {
        "id": "42",
        "username": "author",
        "name": "Author"
      },
      "public_metrics": {
        "like_count": 1,
        "reply_count": 0,
        "repost_count": 0,
        "quote_count": 0,
        "bookmark_count": 2
      },
      "media": [
        {
          "type": "photo",
          "url": "https://pbs.twimg.com/media/example.jpg",
          "alt_text": ""
        }
      ],
      "folders": ["Read later"],
      "sources": ["timeline", "folder"]
    }
  ]
}
```

`warnings` holds human-readable strings. Media URLs are stored as returned. The app does not download media files.

### CSV

One row per unique post. Columns, in this order:

`id,url,created_at,author_username,author_name,text,lang,like_count,reply_count,repost_count,quote_count,bookmark_count,media_urls,folder_names,sources`

`media_urls`, `folder_names`, and `sources` are semicolon-separated. Text is CSV-escaped. The file is UTF-8 with a header row.

### HTML

A single offline page with the account handle, export time, warning banner when `warnings` is non-empty, a search box that filters visible posts by text, author, or folder, and one article per post showing author, date, text, folder names, post link, and media links. The page uses no network requests.

## Truncation rules

The export always writes the posts the API returned. It adds a warning when any of these is true:

- The main bookmarks list ends with no `next_token` after returning 199 or more posts, or after returning 800 or more posts.
- A folder page returns posts and no `next_token` after 20 posts.
- A folder request fails. The warning names the folder. The rest of the export continues.
- Hydration of a folder post id fails. The JSON keeps the id, the URL `https://x.com/i/status/{id}`, and a warning. CSV and HTML include that stub row.

## Error handling

- Cancelled sign-in: stay on Accounts and show that sign-in was cancelled.
- Missing Client ID: block sign-in and point to Settings.
- `401` on an API call: refresh the token once and retry the same call. If refresh fails, mark the account as needing sign-in.
- `403` that names a missing scope or bookmark permission: stop and tell the owner to reconnect the account and approve bookmark access.
- `402` or a credits error: stop and tell the owner to add X API credits.
- `429`: wait until `x-rate-limit-reset`, then retry that request once. If it fails again, stop and keep any posts already fetched only if at least one page succeeded; write the partial export with a warning that the run stopped on rate limit.
- Network failure: retry the failed request twice with a short backoff, then stop with the same partial-export rule as rate limits.
- Empty bookmarks: write the three files with zero posts and no truncation warning.

Partial exports are allowed only after at least one successful bookmarks page. The Files screen labels them as partial.

## Security

- Store access tokens, refresh tokens, and account ids in the platform secure store.
- Store the Client ID in ordinary app preferences. It is not a secret for a public client.
- Do not log tokens, authorization codes, or PKCE verifiers.
- Request only the scopes listed above.
- Remove an account by deleting its tokens and local account record. Existing export files stay on disk.

## Testing

Automated tests use a fake X API and a temporary directory. They cover:

- PKCE challenge generation and `state` mismatch rejection
- Token refresh success and refresh failure
- Main-list pagination until `next_token` is absent
- Folder pagination and hydration of id-only folder posts
- Deduping a post that appears in the main list and a folder
- JSON, CSV, and HTML output, including CSV escaping
- Truncation warnings for a 199-post stop, a 20-post folder page, and a failed folder
- Partial export after a rate-limit stop
- Empty bookmark list

Manual checks on macOS, iOS, Windows, and Omarchy Linux:

- Enter the Client ID, sign in, export, and open all three files
- Confirm tokens survive an app restart
- Remove an account and confirm a later export requires sign-in again

iOS install for personal use is a development or ad-hoc build from Xcode. Desktop builds are local release builds: `.app` on macOS, `.exe` folder on Windows, and a Linux bundle on Omarchy.

## Setup the owner must do

1. Create an X developer account and a Native App.
2. Enable OAuth 2.0 and register `http://127.0.0.1:17823/callback` for desktop and `bookmarkexport://callback` for iOS.
3. Buy API credits.
4. Paste the OAuth 2.0 Client ID into Settings.
5. Add each X account from the Accounts screen.
