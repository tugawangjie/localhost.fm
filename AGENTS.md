

Read the project vision before performing work.

Follow the approved feature specification.

Do not implement functionality without developer approval.

Identify ambiguities and communicate assumptions.

Research using official documentation whenever possible.

Prioritize simplicity and avoid premature complexity.

## Git Workflow and Pull Requests

### Branch Management

- Never commit directly to `main`.
- Create a dedicated feature branch for each feature or related set of tasks.
- Use descriptive branch names, such as `feat/001-basic-audio-playback`.
- When working with multiple agents, coordinate file ownership and use isolated branches or Git worktrees where appropriate.
- The lead agent is responsible for integrating subagent changes into the feature branch.

### Commit Conventions

- Create small, logical commits representing completed tasks or meaningful changes.
- Follow the Conventional Commits naming convention.
- Use concise, descriptive commit messages that explain what changed.
- Avoid vague messages such as `update code`, `fix stuff`, or `changes`.
- Do not commit unrelated changes, temporary files, build artifacts, or secrets.

Examples:

```text
chore(ios): initialize Xcode project
feat(playback): implement play and pause controls
feat(playback): handle audio decoding failures
feat(ui): implement playback screen
test(playback): verify playback state transitions
fix(playback): prevent overlapping audio
docs(001): record verification results
```

### Pull Requests

Once the assigned feature is implemented and available automated tests have been executed:

- Review the complete diff for correctness and unrelated changes.
- Push the feature branch to the remote repository.
- Open one consolidated pull request targeting `main`.
- Use a concise, descriptive PR title.
- Summarize the implementation, testing results, and outstanding limitations.
- Do not claim that unexecuted tests have passed.
- Do not merge the pull request without explicit developer approval.

Use the following PR description format:

## Summary

Briefly describe the purpose of the feature and the primary changes.

## Testing

Summarize tests executed and their results.

## Notes

Identify known limitations, outstanding issues, or required manual verification. Omit this section if none exist.

### Multi-Agent Coordination

Subagents should commit their own logical changes. The lead agent must review and integrate those changes, resolve conflicts, execute final verification, and open the consolidated pull request.

Avoid duplicate pull requests, unnecessary merge commits, and unrelated changes. Maintain a clean, readable Git history.

The developer retains final authority over pull request approval and merging.

