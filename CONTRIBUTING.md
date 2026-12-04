# Contributing

## Workflow

1. Every change starts from an **issue** (user story with Gherkin scenarios, or bug report).
2. Create a branch from `develop`:
   - `feat/<short-description>`
   - `fix/<short-description>`
   - `chore/…`, `docs/…`, `ci/…`
3. Work test-first (see [Testing](docs/TESTING.md)).
4. Open a pull request into `develop`. The PR title follows **Conventional Commits** — it becomes the squash commit.
5. Merge only with all checks green and conversations resolved.

## Commit messages

```
<type>(<scope>): <summary in imperative mood>

feat(scan): estimate calories from a plate photo
fix(scale): read weight from a tilted scale display (#42)
test(scale): reproduce #42 tilted scale display
```

Types: `feat`, `fix`, `test`, `refactor`, `docs`, `chore`, `ci`, `perf`, `build`, `style`, `revert`.

## Before opening a PR

- Run the `Fast` test plan locally (< 1 minute).
- Run `swiftformat .` and `swiftlint`.
- Fill in the PR template, including the Definition of Done checklist.
