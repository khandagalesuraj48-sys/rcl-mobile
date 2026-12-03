# GitHub settings for a safe release (security audit of 04-12-2026 – M-01, M-10)

The workflow files only *name* the protection. GitHub enforces it only after the owner sets what is written here – **the files alone
are not enough**: a person with write access could change a workflow file on a branch. Everything below is done once, in the
browser, by the owner of the repository `khandagalesuraj48-sys/rcl-mobile`. No key, password or signing file is changed by it.

Order matters: do **A → B → C** in one sitting, then run a release with "Publish" unticked to see that it still builds.

## A. The Environment "release" (who may sign and publish)

1. GitHub → the repository **rcl-mobile** → **Settings** → **Environments** → **New environment** → name: `release` (exactly, small
   letters) → **Configure environment**. (If a run already made it, open it from the list.)
2. **Deployment protection rules** → tick **Required reviewers** → add your own account (the owner) → tick **Prevent self-review**
   only if a second trusted person will start the runs; if you start them yourself, leave it unticked (else nobody could approve).
3. **Deployment branches and tags** → choose **Selected branches and tags** → **Add deployment branch or tag rule** → `main` →
   add another → `beta`. Nothing else. (A run from any other branch is then refused by GitHub before it gets a secret.)
4. **Environment secrets** → **Add environment secret** – add these with the SAME values they have today (copy each value from where
   you keep it – the register sheet; GitHub never shows a secret again):

   | Secret | Used by |
   |---|---|
   | `PORTAL_SUPABASE_URL` | release, beta, play, elephant, patch, appstore |
   | `PORTAL_SUPABASE_KEY` | the same – it opens the bucket `app-keys` (the signing keys) |
   | `SHOREBIRD_TOKEN` | release, beta, play, elephant, patch, appstore, shorebird-init |
   | `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` | appstore (when they exist) |
   | `RCL_REPOS_TOKEN` | beta (when it exists) |

5. Only after step 4 is complete: **Settings → Secrets and variables → Actions → Repository secrets** → **delete** the same names
   from the *repository* secrets. From then on a workflow on a branch cannot read them at all – only a job that names the
   Environment `release`, after your approval, on `main` or `beta`.
   Leave these as repository secrets (a branch's check build needs them; they are not signing material):
   `MAPS_API_KEY`, `GOOGLE_SERVICES_JSON`, `FALCON_SUPABASE_URL`, `FALCON_SUPABASE_KEY`, `FALCON_SERVER`, `FCM_SERVICE_ACCOUNT_JSON`.

What changes for you: when a release / beta / Play bundle / patch is started, the run stops at "Waiting for review". GitHub sends
you an e-mail; open the run → **Review deployments** → tick `release` → **Approve and deploy**. One approval a run.

## B. Branch protection (nobody changes `main` or `beta` without a pull request)

1. **Settings** → **Rules** → **Rulesets** → **New ruleset** → **New branch ruleset**.
2. Name: `main and beta`. **Enforcement status: Active**.
3. **Target branches** → **Add target** → **Include by pattern** → `main`; again → `beta`.
4. Tick: **Restrict deletions**, **Block force pushes**, **Require a pull request before merging** (Required approvals: `0` while
   you work alone – the point is that every change is a pull request with a history; set `1` when a second reviewer exists),
   **Require status checks to pass** → **Add checks** → `build` (the job of `build.yml`).
5. **Bypass list**: leave empty (or only your own account, "For pull requests only").
6. **Create**.

(Private repositories need a paid GitHub plan for rulesets; this repository is public, so it is free.)

## C. Actions settings

1. **Settings** → **Actions** → **General**.
2. **Actions permissions** → **Allow khandagalesuraj48-sys, and select non-khandagalesuraj48-sys, actions and reusable workflows**
   → tick **Allow actions created by GitHub** → in the list box write:
   `subosito/flutter-action@*, shorebirdtech/setup-shorebird@*`
   → tick **Require actions to be pinned to a full-length commit SHA** → **Save**.
3. **Fork pull request workflows from outside collaborators** → **Require approval for all outside collaborators** → **Save**.
4. **Workflow permissions** → **Read repository contents and packages permissions** → leave **Allow GitHub Actions to create and
   approve pull requests** unticked → **Save**.

## D. The account itself

1. Your GitHub profile picture → **Settings** → **Password and authentication** → **Two-factor authentication**: on (an
   authenticator app; keep the recovery codes on paper).
2. Repository → **Settings** → **Collaborators**: only the accounts you know; each with 2FA.
3. Repository → **Settings** → **Deploy keys** and **Webhooks**: nothing you do not know.

## What the files do (for reference)
* Every action is pinned to a commit (its version in the comment beside it).
* The jobs that fetch a signing key name `environment: release`.
* The Portal's key is given only to the steps that read the key bucket – not to the build, not to any action.
* Workflows read the repository only; the job that publishes a release and the two jobs that push the pictures of the screens may write.
* A signing key is never made because a download failed (`release.yml` input "FIRST SET-UP ONLY"; `tool/shorebird_keys.sh`).

## Updating a pinned action later
Find the new version's commit (the action's repository → Tags), replace the 40 letters and the version in the comment in every
workflow, open a pull request. Never write a tag (`@v2`) again – GitHub's setting of C.2 refuses it.
