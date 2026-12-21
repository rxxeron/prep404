## Prep404 Git & GitHub Identity Rule

All git commits, tags, pull requests, pushes, and GitHub operations for Prep404 MUST use the repository-specific identities below:

1. **Landing Page** (`microservices/prep404-landing`, `microservices/prep404-landing-figma`):
   - `user.name`: `mazev-erse`
   - `user.email`: `majedulislamrifatmajes@gmail.com`

2. **Payment System** (`microservices/prep404-pay`, `microservices/prep404-billing-service`):
   - `user.name`: `Naseh Areeb`
   - `user.email`: `255581288+NasehAreeb-web@users.noreply.github.com`

3. **All Other Prep404 Repositories** (root `d:\Prep404`, all other `microservices/*` submodules, worktrees, and GitHub Actions workflows):
   - `user.name`: `rxxeron`
   - `user.email`: `121742983+rxxeron@users.noreply.github.com`

4. **Enforcement**:
   - Before committing in any repo, submodule, or worktree, verify `git config user.name` and `git config user.email` match the rule above for that repository.
   - Do not add `Co-Authored-By` trailers with any other author or AI assistant identity.
   - Ensure `gh auth status` has `rxxeron` as the active account (`gh auth switch --user rxxeron` if needed) when pushing to `rxxeron/*` repositories or managing PRs.
   - Any GitHub Actions workflow in the root repo that creates commits (e.g., `peter-evans/create-pull-request`) must explicitly set both `author` and `committer` to `rxxeron <121742983+rxxeron@users.noreply.github.com>`.
