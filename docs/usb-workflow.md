# USB and Portable Repository Workflow

Copy the repository to an external filesystem using a normal file copy or Git
clone. Generated `build/` and `output/` directories are Git-ignored.

```bash
git clone <repository-url>
cd shadhin-bangla-os
make deps
make build
```

Do not store a large ISO or package cache in Git.
