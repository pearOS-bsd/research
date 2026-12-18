# loginwindow: the alert after a forced shutdown (to measure and write later)

Seen 2026-12-18 on a Mac VM (macOS 26.7.2, the owner's photo of the screen, one of the VMs on the development laptop). The VM had been stopped abruptly, not shut down. The original `loginwindow` shows this alert over the desktop wallpaper at login. We do not have it: no file in `apps/loginwindow` or in the docs holds the text.

## What the photo shows

A rounded alert, no title bar, over the login desktop (the Tahoe lake wallpaper), with a yellow warning triangle on the left.

- Bold heading: "You shut down your computer because of a problem."
- Text: "If you want to open the applications that were open when you shut down, click Open."
- Text: "If you do nothing, the computer will continue the login in 16 seconds." The number counts down.
- Buttons, right: "Cancel" and "Open".

Both the text and the countdown are as photographed; other strings of the same alert (for a normal restart) are not known.

## To do

Reproduce it on the Mac VM (stop the VM without a shutdown, boot, log in), measure the frame, fonts, the countdown, which button is default, and what Open and Cancel do (Open reopens the saved application state; Cancel continues the login). Check the strings in `loginwindow`'s resources. Then write it in `apps/loginwindow`.

Picture, reference only, never for the site: `~/.pear/pics/apps/loginwindow-apple-reopen-alert-full.jpg`.

Planned after all applications run on pearOS.
