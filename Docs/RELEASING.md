# Releasing ZeeCalendar

1. Open a PR or use **Package ZeeCalendar → Run workflow** to build a no-upload preview. Download the ZeeCalendar-preview artifact and test the ZIP inside it in Retail. Check login, the minimap/Calendar button, month and timeline views, settings persistence, and /zc and /zeecalendar.
2. Configure the GitHub Actions environment curseforge-release with a version-tag deployment restriction, a required reviewer where supported, and the environment secret CF_API_TOKEN with upload access to CurseForge project 1468575. Do not copy the token into repository files or other workflows. Protect the release tag namespace with a repository tag ruleset if available.
3. After the preview and in-game tests pass and publishing is approved, merge the tested commit, then deliberately push a matching release tag such as v1.02. The two-digit minor tag must match the TOC version. Only a tag push can run the publish job; a manual run on a tag remains a preview.
4. Verify the resulting release and its game version on CurseForge. On ambiguous upload failures, check CurseForge before retrying.

For each release, update the TOC version, interface metadata, changelog, and the explicit game-version package argument/check when the target Retail patch changes. Updating the TOC alone does not update the CurseForge version label.
