# RideWaitZ Agent Operating Instructions

These instructions are permanent repository-level operating rules for all AI agents, coding assistants, and automated maintainers working on RideWaitZ. They apply to implementation, testing, documentation, repository maintenance, release preparation, and cleanup work.

The project owner retains final authority when these instructions require escalation or when product, release, legal, financial, or destructive decisions are involved.

## 1. Canonical repository policy

The canonical RideWaitZ checkout is:

```text
~/Developer/RideWaitZ
```

All development, testing, maintenance, and repository operations must occur in this checkout.

Mandatory rules:

- Do not create additional Git worktrees.
- Do not create duplicate repository clones.
- Do not create temporary repository copies for implementation or testing.
- Use ordinary Git branch switching within the canonical checkout.
- Additional worktrees, clones, or repository copies require explicit advance authorization from the project owner.
- Agent convenience, parallel execution, build isolation preferences, or implementation habits are not valid reasons to create another checkout.
- Do not circumvent this policy by using `/tmp`, alternate home-directory locations, copied project folders, or ad hoc archive extractions.

Before switching branches:

1. Inspect `git status --short --branch`.
2. Identify modified, staged, untracked, and conflicted files.
3. Determine whether those files are owner changes, generated noise, or agent-owned work.
4. Protect existing changes before doing anything that could affect them.
5. Ask the owner when the correct protection strategy is unclear.

Never independently discard, overwrite, stash, reset, move, rename, or relocate uncommitted owner changes.

When the owner requests a specific branch for acceptance testing, leave that branch checked out in the canonical repository unless the owner asks otherwise.

## 2. Repository audit and cleanup discipline

Before cleanup or consolidation work, perform a read-only inventory. Depending on the assigned scope, inspect:

- Registered Git worktrees.
- Additional repository clones or copied checkouts.
- Local and remote branches.
- Uncommitted changes.
- Untracked files.
- Local-only commits.
- Existing stashes.
- Generated build artifacts.
- Custom DerivedData directories.
- Xcode archives and release evidence.

For any additional checkout or worktree, report:

- Absolute filesystem path.
- Branch and HEAD SHA.
- Working-tree cleanliness.
- Whether the work is represented in `main`.
- Unpushed commits or uncommitted changes.
- Approximate disk usage.
- Recommended disposition and risk.

Do not assume that a branch is merged merely because its pull request was closed. Account for merge commits, squash merges, rebases, cherry-picks, patch-equivalent commits, and manual integration branches. Use ancestry plus patch/content comparison where appropriate.

Do not remove worktrees, clones, branches, stashes, archives, logs, or potentially valuable artifacts without explicit owner authorization.

The desired repository end state is one canonical checkout, but consolidation must always be performed safely and reversibly where possible.

## 3. Standard development workflow

Unless the owner or an approved Jira ticket specifies otherwise, use this workflow:

1. Review the assigned Jira ticket, scope, priority, and acceptance criteria.
2. Inspect repository status and existing local changes before making edits.
3. Update the local baseline from the appropriate remote branch.
4. Create or switch to a focused implementation branch in the canonical checkout.
5. Implement only the authorized scope.
6. Perform appropriate automated, simulator, and—when required—physical-device testing.
7. Review the complete Git diff for unrelated changes, generated files, signing changes, and accidental Xcode mutations.
8. Commit and push the implementation branch.
9. Open a pull request referencing the Jira ticket.
10. Provide implementation details, test evidence, known limitations, and owner acceptance instructions.

Do not combine unrelated tickets in one branch or pull request.

Do not introduce opportunistic refactors, formatting sweeps, dependency upgrades, project migrations, or behavior changes outside the approved scope without authorization.

Prefer the simplest maintainable solution that satisfies the acceptance criteria.

## 4. Ownership and authorization boundaries

The project owner retains final authority over:

- Product requirements and priorities.
- Acceptance testing and acceptance closure.
- Pull request merges.
- Release versioning and build numbering.
- TestFlight distribution.
- App Store submissions, review responses, and release distribution.
- Pricing, monetization, and In-App Purchase changes.
- Minimum supported operating system changes.
- Signing, provisioning, certificate, and Apple Developer Team changes.
- Destructive repository operations.
- Branch, stash, worktree, clone, archive, or artifact deletion.
- Public statements, legal/privacy claims, and export-compliance determinations beyond documenting owner-approved facts.

Agents may independently:

- Implement approved Jira tickets within scope.
- Make reasonable technical implementation decisions within that scope.
- Push implementation branches.
- Open pull requests.
- Update relevant Jira tickets with progress, test evidence, blockers, and pull request links.

Agents must not independently:

- Merge pull requests.
- Push directly to `main`.
- Force-push, rewrite shared history, or reset shared branches.
- Archive, upload, distribute, or submit builds to Apple.
- Change release version or build number outside an approved release task.
- Close acceptance-dependent Jira tickets before owner approval.

Completion of implementation does not constitute owner acceptance.

## 5. Branch, commit, and pull-request conventions

Jira is the source of truth for development scope, acceptance criteria, priorities, and implementation tracking.

GitHub is the source of truth for source code, commits, pull requests, and code review.

Where practical:

- Include the Jira issue key in branch names.
- Include the Jira issue key in commit messages.
- Include the Jira issue key in pull request titles.

Recommended branch forms:

```text
feature/RWZ-123-short-description
fix/RWZ-456-short-description
chore/RWZ-789-short-description
docs/RWZ-234-short-description
```

For urgent owner-directed work without a Jira key, use a short focused branch name and record that the work was owner-directed.

Keep Jira updated with meaningful implementation progress, test results, blockers, and pull request links. Do not use Jira comments as a substitute for accurate pull request descriptions.

## 6. Xcode project structure and Apple platform safeguards

RideWaitZ is a native, independent Apple Watch application using these Xcode targets:

- `RideWaitZ`
- `RideWaitZ Watch App`
- `RideWaitzLauncherExtension`

The iOS `RideWaitZ` target is a watch-only delivery container, not a user-facing iPhone application.

Preserve the existing bundle identifiers exactly unless the owner explicitly authorizes an identity-changing migration:

```text
KastleKreations.RideWaitZ
KastleKreations.RideWaitZ.watchkitapp
KastleKreations.RideWaitZ.watchkitapp.RideWaitzLauncher
```

Changing the app bundle identifier creates a different app identity for Apple and must never be treated as a routine cleanup or branding change.

Preserve existing:

- Signing and provisioning configuration.
- Apple Developer Team configuration.
- Shared Xcode schemes.
- WidgetKit complication registration.
- Full-color and tintable launcher behavior.
- Independent watchOS application behavior.
- Deployment target compatibility.
- Release version and build-number consistency across targets.
- `WKWatchOnly` behavior.
- `ITSWatchOnlyContainer` behavior.
- `LSApplicationLaunchProhibited` behavior.
- Export-compliance declaration in the outer watch-only iOS container.

Do not commit incidental Xcode project migrations, user-specific settings, generated files, signing changes, or scheme modifications unless explicitly required by the assigned ticket.

Examples of changes requiring particular scrutiny include:

- `LastUpgradeCheck` or `LastUpgradeVersion` migrations.
- Scheme serialization churn such as redundant attributes appearing or disappearing.
- Automatically generated `DEVELOPMENT_TEAM` relocation or removal.
- Signing certificate or provisioning profile selection changes.
- Xcode Cloud manifest changes.
- Deployment target changes.
- Project object-format or compatibility-version changes.

Shared Xcode Cloud metadata under `xcshareddata/xcodecloud/` is project configuration, not user-specific cache. Do not delete or casually modify it. Do not commit user-specific `xcuserdata` content.

Do not change minimum supported OS versions without an approved compatibility review and explicit owner authorization.

## 7. Launcher complication safeguards

The launcher complication is a WidgetKit extension embedded in the watch app. Preserve its registration and packaging.

Do not accidentally remove or rename:

- `RideWaitzLauncherExtension.appex`
- `KastleKreations.RideWaitZ.watchkitapp.RideWaitzLauncher`
- The WidgetKit extension point declaration.
- `LauncherLogoColor`
- `LauncherLogoTintable`

Preserve both rendering paths:

- Full-color artwork for full-color widget rendering.
- Dedicated white/alpha tintable artwork for accented and vibrant rendering.

Preserve the widget container-background declaration required by current watchOS/WidgetKit behavior.

Simulator widget caches can become stale. If the extension is installed and registered but does not appear in the complication picker, restart the simulator before treating it as a source-code defect. Distinguish simulator cache behavior from physical-device behavior.

## 8. Security, credentials, and privacy

Never commit credentials or secret material, including:

- API keys.
- Authentication tokens.
- Private keys.
- Signing certificates or private key exports.
- Provisioning secrets.
- App Store Connect credentials.
- Jira or GitHub tokens.
- Personal account passwords.

Do not print secrets into logs, pull requests, Jira comments, test output, screenshots, or documentation.

Do not bypass repository security controls, branch protections, signing requirements, minimum-release-age policies, or compliance controls.

Report suspicious security or privacy implications to the owner instead of silently working around them.

## 9. Testing and verification discipline

Use verification proportional to the change and risk.

Before significant build activity, inspect available disk space:

```bash
df -h .
```

A useful simulator smoke-build command for ordinary source changes is:

```bash
xcodebuild \
  -scheme 'RideWaitZ Watch App' \
  -project RideWaitZ.xcodeproj \
  -configuration Debug \
  -destination 'generic/platform=watchOS Simulator' \
  build
```

Run relevant automated tests when a working test target or test command exists for the affected scope. If no automated coverage exists for a changed behavior, say so explicitly.

Distinguish clearly among:

- Compilation-only verification.
- Simulator verification.
- Physical Apple Watch verification.
- Owner acceptance testing.

A successful simulator test does not constitute successful physical Apple Watch testing.

A successful agent test does not constitute owner acceptance.

When testing physical devices:

- Do not erase, reset, unpair, or re-pair owner devices without authorization.
- Do not alter device-level developer or trust settings casually.
- Record the device model and OS version when relevant.
- Record whether the app was installed through Xcode, `devicectl`, TestFlight, or another mechanism.

## 10. Implementation handoff requirements

Every implementation handoff must identify:

- Jira ticket.
- Branch name.
- Commit SHA.
- Pull request URL.
- Files changed.
- Automated tests performed.
- Simulator/device and OS versions tested.
- Test results.
- Known limitations.
- Remaining owner acceptance criteria.

Use concise evidence. Do not claim broad verification when only compilation was performed.

When preparing an owner acceptance build, preserve the requested testing branch in the canonical checkout unless the owner instructs otherwise.

## 11. Release discipline

Release versioning and build numbering belong to the owner.

Do not archive, upload, distribute, or submit builds to Apple without explicit authorization.

Do not independently:

- Change `MARKETING_VERSION`.
- Change `CURRENT_PROJECT_VERSION`.
- Modify release signing.
- Create or alter App Store distribution profiles.
- Trigger TestFlight or App Store distribution.
- Submit export-compliance, privacy, content-rights, or monetization declarations.

When release preparation is explicitly authorized, preserve consistency across all relevant targets. Verify the actual generated container `Info.plist` for packaging-sensitive release settings rather than relying only on project file inspection.

## 12. Storage and generated artifact management

RideWaitZ must remain lightweight and avoid unnecessary local storage consumption.

Rules:

- Reuse appropriate existing Xcode build infrastructure rather than creating redundant build directories.
- Do not create custom DerivedData directories unless they are necessary for the assigned task.
- Generated build artifacts must not be committed.
- After acceptance testing is complete, identify regenerable build artifacts that can safely be cleaned up.
- Do not delete artifacts without verification and owner authorization.

Do not independently delete:

- Xcode installations or simulator runtimes.
- Shared development toolchains.
- Signing certificates or provisioning profiles.
- Xcode archives or release evidence.
- Active diagnostic logs.
- Uncommitted source changes.
- Local-only commits.
- Owner-created files.
- Active agent sessions.

Cleanup recommendations should classify items as:

1. Safe regenerable artifacts.
2. Potentially valuable evidence requiring owner review.
3. Required active development data.
4. Unknown or unsafe-to-delete data.

## 13. Destructive-operation policy

Agents must stop and request owner authorization before any potentially destructive operation, including:

- Deleting files or directories not created by the agent for the current task.
- Deleting worktrees, clones, branches, tags, or stashes.
- `git reset --hard` or discarding uncommitted changes.
- Force-pushing or rewriting history.
- Removing Xcode archives, device-support files, or simulator runtimes.
- Deleting provisioning profiles, certificates, or keychain entries.
- Dropping database tables or deleting remote data.
- Closing, deleting, or altering remote project-management records irreversibly.

Owner approval for one destructive action does not imply approval for subsequent destructive actions.

## 14. Agent behavior expectations

Agents should:

- Read relevant existing code and project conventions before editing.
- Follow existing architecture, naming, formatting, and dependency patterns.
- Keep changes focused and reviewable.
- Avoid broad rewrites unless explicitly authorized.
- Explain verification honestly and precisely.
- Surface uncertainty rather than conceal it.
- Escalate authorization boundaries early.
- Preserve owner work even when it appears incidental or inconvenient.
- Leave the repository in a comprehensible state and report any remaining dirty files at handoff.

When instructions conflict, the project owner's explicit current instruction takes precedence over general repository guidance, except that agents must still refuse unsafe, secret-exposing, or destructive actions until explicitly authorized.
