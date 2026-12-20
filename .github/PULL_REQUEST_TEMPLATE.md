## Summary

<!-- Briefly describe what this PR changes and why. -->

Closes #

## Type of Change

- [ ] `feat`: New feature, stack option, command, or MCP tool
- [ ] `fix`: Bug fix
- [ ] `docs`: Documentation update
- [ ] `refactor`: Code refactoring without behavior change
- [ ] `test`: Adding or updating tests
- [ ] `chore`: Tooling, build, or maintenance
- [ ] `ci`: CI/CD workflow change

## CleanForge Verification Checklist

- [ ] Ran `dart run tool/build_bundles.dart` (if any file under `bricks/` changed) and committed updated `lib/src/bundles/`
- [ ] `dart format --output=none --set-exit-if-changed .` passes
- [ ] `dart analyze --fatal-infos` passes
- [ ] `dart test` passes (with new/updated tests covering the change)
- [ ] `dart run tool/verify_stacks.dart` passes (if templates, wiring, AST, or config changed)
- [ ] `README.md`, `docs/`, or `AiRulesGenerator` updated if user-facing behavior or generated architecture changed
- [ ] No stray `stdout` prints added to `cleanforge mcp` execution paths
- [ ] No secrets, tokens, or local absolute paths committed

## Screenshots / Terminal Output (Optional)

<!-- Paste helpful CLI output, diff previews, or test results here. -->
