# Publish This Repository To GitHub

The local Git repository has already been created and committed.

Commit author configured in this repository:

- Name: Abdul Khader Ahmed
- Email: abdulkhaderahmed7@gmail.com

## Option 1: Publish With GitHub Website

1. Go to https://github.com/new
2. Create a repository named:

```text
deprivation-funding-fairness-audit
```

3. Do not initialise it with a README, `.gitignore` or license, because this local repo already has those files.
4. Then run:

```bash
cd "/Users/abdulkhader/Documents/MSc Apps/deprivation-funding-fairness-audit"
git remote add origin https://github.com/YOUR-GITHUB-USERNAME/deprivation-funding-fairness-audit.git
git push -u origin main
```

Replace `YOUR-GITHUB-USERNAME` with your actual GitHub username.

## Option 2: Publish With GitHub CLI

If you install and authenticate GitHub CLI:

```bash
brew install gh
gh auth login
cd "/Users/abdulkhader/Documents/MSc Apps/deprivation-funding-fairness-audit"
gh repo create deprivation-funding-fairness-audit --private --source=. --remote=origin --push
```

Use `--public` instead of `--private` if you want the repository to be visible publicly.

## Current Local Status

The repository currently has no remote because this environment does not have GitHub CLI or a GitHub token available.

