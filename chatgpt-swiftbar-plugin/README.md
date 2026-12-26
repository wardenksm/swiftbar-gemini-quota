# ChatGPT Quota for SwiftBar

SwiftBar plugin that displays the ChatGPT/Codex quota windows for the signed-in Codex account.

## Requirements

- macOS
- SwiftBar
- Codex CLI signed in with `codex login`
- Python 3 (included with macOS developer tools or install separately)

## Install

```bash
bash chatgpt-quota.1m.sh --install
```

In SwiftBar settings, set the plugin folder to `~/Documents/SwiftBarPlugins-ChatGPT`.
This folder can be selected instead of the Gemini plugin folder when switching providers.

The plugin reads the existing Codex CLI login from `~/.codex/auth.json` and requests quota data from the ChatGPT usage endpoint. It does not need an API key. The access token is used only for the request and is not printed or saved by the plugin.

## Refresh

SwiftBar refreshes the plugin once per minute. You can also choose **지금 새로고침** from the plugin menu.

The menu shows the rate-limit windows returned by the account. Window names and reset times can vary by plan and workspace.

## Troubleshooting

- Sign in again with `codex login` if the plugin reports an authentication error.
- If SwiftBar does not show the plugin, select `~/Documents/SwiftBarPlugins-ChatGPT` as its plugin folder and refresh all plugins.
- If quota data cannot be fetched, check the network connection and confirm that the signed-in Codex account can access ChatGPT usage information.
