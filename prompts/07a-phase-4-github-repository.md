# Phase 4 GitHub Repository Prerequisite
Status: Executed
Purpose: Safely publish the local ARC lab to a new private dedicated GitHub test repository.

## Approved Prompt

```text
PREPARE THE LOCAL ARC LAB FOR GITHUB AND PUSH IT TO A NEW PRIVATE
DEDICATED TEST REPOSITORY.

This is a prerequisite continuation of Phase 4.

Current workspace:

C:\Users\CharanSaiM\arc-local-lab

Current state:

[Cluster][minikube]                  Running
[Namespace][arc-systems]             Active
[Deployment][arc-gha-rs-controller] Healthy

Phase 4 is waiting because no dedicated GitHub test repository exists.

GOAL

Create/use a dedicated private GitHub repository named:

arc-local-lab

and push the existing local project into it safely.

Then pause so I can create the fine-grained ARC PAT manually.

IMPORTANT IDENTITY SEPARATION

Do NOT use the future ARC PAT to authenticate git push.

Git repository authentication and ARC authentication are separate.

Git push authentication:
local Git
    ↓
GitHub CLI / Git Credential Manager
    ↓
GitHub repository

ARC authentication:
[AutoscalingRunnerSet][cherry-local]
    ↓
[Secret][arc-github-auth]
    ↓
fine-grained PAT
    ↓
GitHub API


==================================================
STEP 1 - READ-ONLY SECURITY REVIEW
==================================================

Before initializing or pushing Git:

Inspect:

C:\Users\CharanSaiM\arc-local-lab\.gitignore

Confirm it excludes credential-bearing or local-only artifacts including,
where applicable:

- tokens
- credentials
- *.pem
- *.key
- kubeconfig
- secret files
- temporary files
- logs
- local environment files

Do not weaken the existing .gitignore.

Scan the workspace for possible credentials before Git initialization.

Look for patterns such as:

github_pat_
ghp_
gho_
ghu_
ghs_
ghr_
Bearer
Authorization:
client_secret
private_key
password
token=

Do not print any discovered credential value.

If a likely real credential is found:

STOP.

Report only:
- affected filename
- approximate location
- credential type suspected

Do not commit or push anything.


==================================================
STEP 2 - CHECK LOCAL GIT STATE
==================================================

Run:

git --version

Then inspect:

git status

The previous lab report indicated this workspace was NOT yet a Git
repository.

If it is unexpectedly already a Git repository:

STOP and report its:
- current branch
- remotes
- status

Do not overwrite Git history.


==================================================
STEP 3 - INITIALIZE LOCAL REPOSITORY
==================================================

Only if the directory is not already a repository:

Change directory to:

C:\Users\CharanSaiM\arc-local-lab

Initialize Git:

git init

Set the primary branch:

git branch -M main

Do not change global Git user configuration automatically.

Inspect:

git config user.name
git config user.email

If either is missing:

STOP and ask me before setting identity.

Do not invent my Git identity.


==================================================
STEP 4 - REVIEW EXACTLY WHAT WILL BE COMMITTED
==================================================

Run:

git status --short

Review files that would be added.

Stage:

git add .

Then run:

git status

and:

git diff --cached --stat

and inspect the staged filenames.

Perform another credential scan against staged/source-controlled content.

Confirm no credential file or token is staged.

If suspicious content is staged:

STOP.

Do not commit.


==================================================
STEP 5 - INITIAL COMMIT
==================================================

After the staged content has passed review:

git commit -m "Initial ARC local lab setup"

Expected outcome:
one initial commit containing the existing reproducible ARC local lab.

Report the commit SHA.


==================================================
STEP 6 - DETERMINE GITHUB REPOSITORY CREATION PATH
==================================================

Check whether GitHub CLI exists:

gh --version

If GitHub CLI is NOT installed:

Do NOT install it automatically.

STOP at repository creation and tell me to create this repository manually
in the GitHub web UI:

Repository name:
arc-local-lab

Visibility:
Private

IMPORTANT:

Create it as an EMPTY repository.

Do NOT initialize it with:
- README
- .gitignore
- License

The existing local project already contains its own files.

Then ask me for the repository HTTPS URL.

Do not proceed until I provide it.


IF GitHub CLI IS INSTALLED:

Check:

gh auth status

If GitHub CLI is not authenticated:

Do NOT request or use the ARC PAT.

Pause and ask me to authenticate GitHub CLI using its normal interactive
browser login.

If GitHub CLI is authenticated to my personal GitHub account:

Create a PRIVATE empty repository using the existing local repository:

gh repo create arc-local-lab `
  --private `
  --source . `
  --remote origin

Do NOT push until the configured remote has been validated.


==================================================
STEP 7 - VALIDATE REMOTE
==================================================

Run:

git remote -v

Confirm origin points ONLY to the new dedicated:

arc-local-lab

GitHub repository.

If origin points anywhere else:

STOP.

Do not push.


==================================================
STEP 8 - PUSH
==================================================

Push using normal GitHub authentication:

git push -u origin main

Do not embed usernames, passwords, or PATs into the remote URL.

Desired outcome:

main -> origin/main

Then validate:

git status

Expected:

On branch main
Your branch is up to date with 'origin/main'
nothing to commit, working tree clean


==================================================
STEP 9 - RECORD REPOSITORY URL
==================================================

After successful push, record the non-secret repository URL in:

helm/runner-values.yaml

as:

githubConfigUrl: "<ACTUAL_REPOSITORY_URL>"

Keep:

githubConfigSecret: arc-github-auth
runnerScaleSetName: cherry-local
minRunners: 0
maxRunners: 2

Do NOT create [Secret][arc-github-auth] yet.

Do NOT put any PAT into this file.


==================================================
STEP 10 - DOCUMENT THIS PREREQUISITE
==================================================

Save this approved instruction as:

prompts/07a-phase-4-github-repository.md

Update:

prompts/README.md
docs/phase-status.md

Record:
- repository name
- repository URL
- visibility
- initial commit SHA
- remote name
- push result

Never record credentials.


==================================================
STOP BEFORE PAT CREATION
==================================================

After the repository is successfully pushed:

STOP.

Do NOT:

- generate a PAT automatically
- request that I paste the PAT into chat
- create [Secret][arc-github-auth]
- install gha-runner-scale-set
- execute Phase 5
- create runner Pods

Final report:

GITHUB REPOSITORY SETUP STATUS: PASS or FAIL

Include:

1. Secret scan result
2. Git initialization result
3. Branch
4. Initial commit SHA
5. GitHub CLI availability
6. GitHub authentication method used for git push
7. Repository URL
8. Repository visibility
9. Remote origin
10. Push status
11. runner-values.yaml repository URL state
12. Documentation updated
13. Confirmation no ARC PAT was created or stored
14. Exact next action

Exact next action after PASS:

Create a fine-grained PAT manually for ARC, scoped ONLY to this dedicated
repository, with Repository permission:

Administration: Read and write

Then resume Phase 4.

STOP.
```

## Result

Date: 2026-09-25
GITHUB REPOSITORY SETUP STATUS: FAIL — waiting for Git identity

- Security review: `.gitignore` excludes local credentials, token/PAT/key files, kubeconfig copies, temporary files, logs, and local environment files. A workspace scan found one file containing review terms: this approved prompt. A stricter scan found zero credential-shaped values.
- `git --version` returned 2.55.0.windows.5. Before initialization, `git status` returned exit code 128 because the workspace was not a Git repository, as expected.
- Initialized the existing lab workspace with `git init` and selected branch `main` with `git branch -M main`.
- `git config user.name` and `git config user.email` were both missing. Stopped at the required identity gate and asked the user for a repository-local Git author name and email. No global Git configuration was changed.
- No files were staged, no commit was created, GitHub CLI availability/authentication was not checked, no GitHub repository or remote was created, and no push was attempted.
- `helm/runner-values.yaml` remains unchanged and has no repository URL or token. No ARC PAT, Kubernetes Secret, or runner resource was created.
- Next action: after the user supplies and approves a repository-local Git author name and email, continue this approved prerequisite from the identity gate.
