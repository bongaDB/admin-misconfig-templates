# Admin & Dashboard Misconfiguration Templates

A small collection of [Nuclei](https://github.com/projectdiscovery/nuclei) v3
templates for common misconfigurations in widely-deployed admin panels and
dashboards: **Grafana, Jenkins, phpMyAdmin, and Adminer**.

It covers exposed panels, unauthenticated/debug endpoints, and default or weak
credentials.

> ⚠️ **Legal / authorized use only.** Several templates (the `default-login`
> ones) actively submit credentials or probe administrative endpoints. Running
> them against a host you do not own or do not have **written** permission to
> test may be illegal. You are responsible for how you use this collection. Only
> point it at systems in scope of an authorized engagement.

## Requirements

- Nuclei v3 (`v3.11+` recommended). Install:
  ```bash
  go install github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest
  ```

## Using the collection

Clone it, then point nuclei at the folder with `-t`:

```bash
git clone https://github.com/<account>/admin-misconfig-templates.git

# run the whole collection against a target
nuclei -t admin-misconfig-templates/ -u https://target.example.com

# run one category only
nuclei -t admin-misconfig-templates/exposed-panels/ -u https://target.example.com

# run only the safe (non-intrusive) templates by tag
nuclei -t admin-misconfig-templates/ -tags exposure -u https://target.example.com

# run against a list of hosts
nuclei -t admin-misconfig-templates/ -l hosts.txt
```

To **exclude** the intrusive credential checks, filter them out by tag:

```bash
nuclei -t admin-misconfig-templates/ -etags default-login -u https://target.example.com
```

## Validating the templates

A helper script runs `nuclei -validate` over every template:

```bash
./validate.sh
```

All templates in this repo pass `nuclei -validate` against the v3 engine schema
(tested with nuclei v3.11.1).

## Templates

| Template | Category | Detects | Severity |
| --- | --- | --- | --- |
| `grafana-login-panel` | exposed-panels | Exposed Grafana login page | info |
| `jenkins-dashboard-exposed` | exposed-panels | Exposed Jenkins (via `X-Jenkins` header) | info |
| `phpmyadmin-panel-exposed` | exposed-panels | Exposed phpMyAdmin login | low |
| `adminer-panel-exposed` | exposed-panels | Exposed Adminer panel | low |
| `grafana-version-disclosure` | debug-endpoints | Grafana version via `/api/health` | info |
| `grafana-datasources-unauth` | debug-endpoints | `/api/datasources` readable without auth | high |
| `jenkins-script-console-exposed` | debug-endpoints | Groovy script console reachable (RCE surface) | critical |
| `jenkins-api-json-exposed` | debug-endpoints | `/api/json` readable anonymously | medium |
| `jenkins-user-enumeration` | debug-endpoints | User list via `/asynchPeople/` | low |
| `phpmyadmin-setup-exposed` | debug-endpoints | `/setup/` directory reachable | medium |
| `adminer-version-disclosure` | debug-endpoints | Adminer version string | info |
| `grafana-default-login` | default-creds | Grafana `admin:admin` login succeeds | high |
| `jenkins-anonymous-admin` | default-creds | `/manage` reachable without auth | high |
| `phpmyadmin-default-login` | default-creds | phpMyAdmin root with empty/`root` password | critical |
| `adminer-login-form-available` | default-creds | Adminer login form present (DB-pivot precondition) | medium |

## Testing status

Every template was validated against the nuclei v3 schema, and all but one were
confirmed to fire against a local mock of each service (and to **not** fire
against a hardened mock that rejects default creds and returns 401/403 — no
false positives).

The exception is **`phpmyadmin-default-login`**: it is schema-valid and uses the
correct two-step flow (extract the CSRF token + session cookie from the initial
GET, then submit the login), but its end-to-end behaviour could not be verified
without a real phpMyAdmin backed by a MySQL server. Verify it against a real
instance before relying on it, and adjust the token regex if your phpMyAdmin
version renders the login form differently.

## How detection works

- **exposed-panels / debug-endpoints** use `GET` requests and match on
  fingerprint strings (body words, headers like `X-Jenkins`, JSON keys). They do
  not change state.
- **default-creds** actively test access:
  - `grafana-default-login` POSTs `admin:admin` to `/login` and matches the
    "Logged in" response.
  - `phpmyadmin-default-login` extracts the CSRF token, then tries `root` with an
    empty password and with `root`.
  - `jenkins-anonymous-admin` checks whether `/manage` is reachable without auth.
- Matchers use `condition: and`/`or` plus `negative` matchers (e.g. "not
  Unauthorized") to cut down on false positives.

## Caveats & limitations

- **Fingerprint-based.** Heavily customised themes, reverse proxies, or stripped
  error pages can cause false negatives. Confirm findings manually.
- **Path guessing.** Panel paths (`/phpmyadmin/`, `/adminer.php`, …) are the
  common defaults; non-standard install paths will be missed.
- **Intrusive templates change nothing destructive**, but they do send real
  login attempts — expect them to show up in target logs and possibly trip
  lockouts or WAF rules.
- **No exploitation.** `jenkins-script-console-exposed` only detects that the
  console is reachable; it does not execute code.

## License

MIT
