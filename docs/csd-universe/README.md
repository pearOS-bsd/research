# csd-universe: what Apple's coreservicesd shares, and what ours shares

`apple.txt` is the output of `csd-univ com.apple.CoreServices.coreservicesd 0` (d/darwin/coreservicesd) against the Mac's own coreservicesd (macOS 26.7.2) on the lab VM (FreeBSD 14.5 + darwinator,
one volume "/" with the Mac-like data volume of darwinator), 2026-12-23.  `ours.txt` is the same program against our coreservicesd (`csd-selftest`, one process).  Client addresses are not printed.
`diff <(sed -n '/session root/,$p' apple.txt) <(sed -n '/session root/,$p' ours.txt)` shows the fields that are not equal yet (see CORESERVICESD-WIRE.md, "Compared with Apple's daemon").
