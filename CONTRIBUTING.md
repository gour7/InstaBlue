# Contributing to InstaBlue

Thanks for helping! Bug reports, screenshots of screens that are still gray or glassy, and pull
requests are all welcome.

## Reporting a bug

Open an issue with the **Bug report** template and include:

- the InstaBlue version and your Instagram version (both shown in the menu: tap Home three times,
  or long-press anywhere with three fingers);
- your iOS version and how you installed InstaBlue (sideloaded IPA with which signer, or jailbreak);
- a screenshot of the problem, **without personal information**;
- whether the problem goes away with *Turn everything off* in the menu.

Never attach a decrypted IPA.

## Suggesting a feature

Use the **Feature request** template. Features that only rely on public iOS behaviour are the
easiest to add; features that need Instagram's private code require its class and method names
for the exact Instagram version.

## Pull requests

1. Fork the repository and create a branch from `main`.
2. Build locally (see *Building* in the README) or let GitHub Actions build your branch.
3. Keep changes focused and follow the existing style:
   - every hook is guarded (only installs if the class or method exists);
   - nothing modifies Instagram's app-wide state (Info.plist, configuration, account, network);
   - hot paths must not allocate;
   - every feature has a switch in `Sources/Core/Prefs` and a line in the menu.
4. Bump `Version:` in `control` when the change should ship as a release.
5. Fill in the pull request template. The *Verify dylib* CI step must pass.

By contributing you agree that your contribution is released under the [MIT License](LICENSE).
