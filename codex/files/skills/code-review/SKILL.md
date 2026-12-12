---
name: code-review
description: Review a GitHub pull request for actionable regressions and violations of repository instructions. Use when asked to review a PR by number, URL, or current branch.
---

Identify the requested pull request and read its metadata and diff using the available GitHub integration or `gh`. Keep the current checkout. If the PR is closed, a draft, or already has the requested review, report that before spending time on a review unless the user asked to proceed anyway.

Read the applicable repository instructions and enough surrounding code to trace the changed behavior. Include only findings introduced by the PR that you can verify and that the author can act on. Check that each finding has a concrete failure scenario or an applicable repository rule. Attach the narrowest affected location and lead with the most consequential findings.

Report findings in the conversation, or say that no actionable issues were found. Post to GitHub only when explicitly asked.
