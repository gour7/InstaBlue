## Summary

<!-- What does this change and why? -->

## Checklist

- [ ] Every new hook is guarded (only installs if the class or method exists)
- [ ] Nothing modifies Instagram's app-wide state (Info.plist, configuration, account, network)
- [ ] New features have a switch in `Sources/Core/Prefs` and a line in the menu
- [ ] README updated if behaviour changed
- [ ] `Version:` bumped in `control` if this should ship as a release

## Testing

<!-- Instagram, iOS and install method used; what you checked on device. Screenshots without personal information. -->
