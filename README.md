# DoYouHost.app-shared

Packages shared between the DoYouHost mobile apps (bambuddy-mobile,
lubelogger-mobile). One package per directory under `packages/`.

Consumed by path while an API is still settling, and by a pinned git tag once it
is not — the same rule the OpenTofu modules follow.

| package | what it is |
|---|---|
| [`app_report_client`](packages/app_report_client) | client half of [app-report-relay](https://github.com/DoYouHost/app-report-relay): ticket transport, on-disk outbox, log redaction |
| [`app_diagnostics`](packages/app_diagnostics) | the other half — the recording session, the log record and its file mirror, the cross-isolate merge, the review summary, and the probes over taps, routes, requests, errors and lifecycle |
| [`app_report_ui`](packages/app_report_ui) | the report screens — the guided flow, the recording bar that follows the user around the app, and the review that decides where the log goes |
| [`dash_ui`](packages/dash_ui) | the design system — tokens resolved per brightness and brand (a brand may carry its own grounds, `DashSurfaces`, or be generated from a Material scheme pair with `DashBrand.fromSchemes`), the type scale, the spacing scales (`DashSpace`, and Wear Material 3's `WearSpace` for a watch), the screen chrome, the Material theme, and the contrast audit each app runs on its brand |
| [`dash_kit`](packages/dash_kit) | the Dash widgets that name themselves in the diagnostic log — the confirmation dialog, the load-error and empty views, the bottom sheet, the snack bar, the width cap, the spinners, the button pair, the logged app bar, the form fields — the select, the filter select and the picker field — the date pickers, the segmented toggle, the settings rows, the row of an installed item with its remove button, the search field and bar, the stepper, the progress bar, the inline note, the sheet surfaces, the refresh-on-return wrapper, closing the route a widget sits in after an await, the refusal a form says wherever the user is by then, scrolling to an error that appeared below the fold, and the lazy grid of cards |
| [`app_gateway`](packages/app_gateway) | a login gateway in front of a self-hosted server (Cloudflare Access, Authentik, Authelia, Tinyauth, oauth2-proxy) — the credential bound to one https host (the cookies of a browser sign-in, or fixed headers), the HTTP client that adds it late and never lets it, or an `X-API-Key`, follow a redirect to another origin, and the check that tells a gateway's refusal from the server's answer by asking the server's address who is there, with the Dio probe that applies it, and the check that a WebView sign-in opened the server — no UI, no storage, no WebView |
| [`app_gateway_ui`](packages/app_gateway_ui) | the sheet that asks for a gateway's fixed credential, tries it and hands it over to be saved, in nine languages — no storage, no WebView |
| [`app_server`](packages/app_server) | the servers an application is set up with and the address each is reached at now — the registry over the application's storage, the choice between a default address and a local one used only on listed Wi-Fi networks, the Dio interceptor that follows it and repeats a read (never a write) after a switch, and the HTTP client that keeps trust, client certificate and gateway credential per origin — no storage, no plugin, no UI |
| [`app_network`](packages/app_network) | an Android plugin: the name of the connected Wi-Fi, the signal that the network changed, and the steps of the location permission that reading the name takes — declares no location permission itself |
| [`app_server_ui`](packages/app_server_ui) | the screens for `app_server` and `app_network`: a server's page, the sheet of one address, the optional local address step, the home networks, the server switcher and the location disclosures, in nine languages — no storage, the application passes values and callbacks |
| [`app_guards`](packages/app_guards) | source scans that hold an application to the Dash standards, for its tests to assert on — spacing from `DashSpace` (or, on a watch, `WearSpace`), a `Wrap` that sets `runSpacing`, no one-letter word at a line end, no finder spelling out the copy, no action outcome kept from a user who left — and the tools both applications run from their `justfile`: the one-letter-word glue, the LanguageTool check, the log-coverage scan, the translation-sync report, the Play bundle versions, Google Play publishing and the commit-message hook — each configured by a file in the application |
| [`app_test_kit`](packages/app_test_kit) | the test harness both applications need the same way — a request log to assert on, an exact-body mock server, a scripted adapter, a clock and a timer the test drives, the diagnostic-id finders, a phone-shaped window and fixtures |
| [`app_update`](packages/app_update) | whether Google Play has a newer version of the application, and the flexible in-app update that fetches and installs it — Play installs only, no UI |
| [`app_news_core`](packages/app_news_core) | the signed news feed an application reads from news.doyouhost.dev — canonical JSON, the hybrid Ed25519 + ML-DSA-87 check, the payload, targeting by app version, the language pick and the link allow-list, and the client that fetches it from several hosts with a stored last good feed — the transport and the storage are the application's, so no network, no storage, no UI |
| [`app_news_ui`](packages/app_news_ui) | what an application needs around `app_news_core` to show its news — the Dio transport that holds a feed to a byte ceiling while it reads (and names the application, Cloudflare refuses a library's default agent), the state in a file that never lets the serial go down, and the cleaning of a post's HTML before a WebView sees it: only listed tags and attributes, the post's own pictures inlined, links only to allowed hosts, no script and nothing fetched from the network — the publisher's public keys and the client put together from all of it, and the inbox card, the post page and the video screen built from them |
| [`app_usage`](packages/app_usage) | opt-in, anonymous "which parts are used": the screens a user opened, the writes the server accepted and the named controls pressed on a local day, kept as a set (no counts, no times, no order) and sent to a self-hosted Aptabase once the day is over — consent, the ledger, the flush and the three trackers; the consent side is `app_usage_ui` |
| [`app_usage_ui`](packages/app_usage_ui) | the consent side of `app_usage` — the one-time question, the page that says what is sent, in nine languages, and the controller that records only while the answer is yes; what the texts promise about its own data is the application's |
| [`app_util`](packages/app_util) | small things both apps need the same way — tolerant JSON coercion, user-typed numbers, text measurement, platform-channel queries, byte sizes and hex colours, the demo-mode HTTP adapter, the server address, an imported private CA, the end of a JWT, the web-link filter, the reconnect backoff, the retry of a failed read, server reachability, currency symbols, name ordering and a stable digest, and the classification of a failed request |

Besides the packages, [`.github/workflows`](.github/workflows) holds the two
workflows both applications call rather than copy: the GitHub Pages deploy and
the `@claude` job with its permission gate. Each application keeps its own
trigger and passes in what differs. They are called at `@master` rather than at
a tag — nothing about them resolves through pub, so a fix here should reach both
applications without waiting for a release.

[`docs/candidates.md`](docs/candidates.md) lists what else was measured as
shareable, with the blocker on each.

## Licence

[AGPL-3.0](LICENSE), the same as the applications that consume these packages —
bambuddy-mobile, lubelogger-mobile and the bambuddy server itself.
