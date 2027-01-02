# Changesets

Run `npm ci` and `npm run changeset` to record a user-facing change. Commit the
generated Markdown file with your PR. Changesets opens a version PR that updates
the changelog and the versions in `package.json`, `package.blood`, and the CLI.
Merging that PR on `main` publishes the corresponding GitHub release, not an npm
package.
