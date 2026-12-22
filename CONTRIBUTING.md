# Contributing

## Development host

Use Debian 12 (amd64) whenever possible. Install required tools with:

```bash
make deps
```

Validate changes with:

```bash
make configure
make test
make verify
```

Do not add package repositories outside the official Debian repositories
without documenting the source, license, maintenance owner, and integrity
verification method.

## Changes

- Keep package selection in `packages/*.txt`.
- Keep build behavior in `scripts/`.
- Keep machine-independent configuration in `config/`.
- Do not commit files under `build/` or `output/`.
- Use ASCII where practical and UTF-8 for documentation.
- Run `bash -n` for changed scripts.
- Add focused tests for behavior introduced by a change.

## Commit and push

```bash
git init
git add .
git commit -m "Initial Shadhin Bangla OS Phase 1"
git branch -M main
git remote add origin git@github.com:<owner>/shadhin-bangla-os.git
git push -u origin main
```

Tag an accepted release after verification:

```bash
git tag -a v1.0.0 -m "Shadhin Bangla OS 1.0"
git push origin v1.0.0
```
