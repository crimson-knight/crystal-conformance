# Release checklist

A release of the suite is a commit on `main` that the compiler's CI will pin
by its full SHA.

1. Run the macOS workflow manually on the release commit
   (`gh workflow run conformance.yml -R crimson-knight/crystal-conformance --ref main`,
   or Actions > conformance > Run workflow) and wait for every macOS job
   (harness specs, every shard, and conformance result) to pass before tagging.
   Pull requests and default-branch pushes skip macOS until our own macOS test
   VMs take over.
2. Tag the commit that passed and push the tag; the tag push runs the full
   workflow again on that commit:

   ```sh
   git tag -a vYYYY.MM.DD -m "crystal-conformance vYYYY.MM.DD" <full commit sha>
   git push origin vYYYY.MM.DD
   ```

3. Pin callers to the tagged commit's full 40-character SHA, both in `uses:`
   and in `suite_sha`.
