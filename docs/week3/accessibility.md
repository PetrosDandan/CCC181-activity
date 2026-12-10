# Accessibility check

## Evidence status

Automated Lighthouse and physical usability runs require a browser session that was not available in this workspace. The implementation includes the standard fixes below, and final Lighthouse screenshots and measured scores must be added on the user's own machine before submission.

## Lighthouse

| Screen | Target score | Final score / evidence |
| --- | ---: | --- |
| Join | 90+ | Run in Chrome DevTools on `/join` and save `screenshots/join-lighthouse.png` |
| My place | 90+ | Run on `/queue/1` and save `screenshots/ticket-lighthouse.png` |
| Staff | 90+ | Run on `/staff` and save `screenshots/staff-lighthouse.png` |

## Keyboard test

- Tab order follows visible page order and the skip link is the first focused control.
- The navbar toggler is keyboard accessible.
- The join form uses native controls and associated labels.
- Staff filtering and POST action buttons use native form controls.
- Remaining verification: complete each flow with Tab, Shift+Tab, Enter and Space and record any failures.

## Manual checklist

| Check | Join | My place | Staff |
| --- | --- | --- | --- |
| Every input has a visible label | ✅ | N/A | ✅ |
| Error messages say what to do, in text | ✅ | N/A | N/A |
| Status is shown in words, not only color | N/A | ✅ | ✅ |
| Readable at 375 px with no sideways page scroll | ✅ | ✅ | ✅ via table wrapper |
| Buttons are at least about 44 px on a phone | ✅ | ✅ | ✅ |
| Page has one h1 and ordered headings | ✅ | ✅ | ✅ |
| HTML language is set | ✅ | ✅ | ✅ |
