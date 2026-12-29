# coreservicesd: the CarbonCore server (macOS 26.7.2, x86_64)

Not Launch Services.  `com.apple.CoreServices.coreservicesd` (job `com.apple.coreservicesd`, `/System/Library/CoreServices/coreservicesd` -> `CarbonCore.framework/Support/coreservicesd`, `ResetAtClose`, `EnableTransactions`,
`POSIXSpawnType Interactive`) serves CarbonCore.  The Launch Services daemons are `lsd` and `launchservicesd` (LAUNCHSERVICES-WIRE.md).

Evidence tags: **[decompiled]** CarbonCore from the dyld cache (`~/.pear/extracted/cc/CarbonCore`, REA/Ghidra; symbols are kept), **[captured]** the binary run on the lab VM under a private launchd, **[strings]**.

## The program
The binary (27 KB x86_64 slice, plus arm64e) is only `main`: it calls `__CoreServicesServerMain` of CoreServices.framework (= CarbonCore) **[decompiled]**.  Entitlements: `com.apple.private.vfs.fsevents-watcher`, `com.apple.system-task-ports.token.control`.
`__CoreServicesServerMain`: `EnterSandbox`, `openlog`, `bootstrap_check_in(getCheckinName())` (the name is `com.apple.CoreServices.coreservicesd`, overridable with the environment variable `CORESERVICESD_SERVICE_NAME` **[strings, captured]**),
`SCServerSession::CreateSystemSession(port)`, the DiskArbitration listener, a distributed notification (session will logout), `CFRunLoopRun`.

## Wire: four MIG subsystems on the one service
`SCServerSession::dispatch_mach_msg` tries, in order, `_SharedCacheSession_server_routine`, `_SharedCache_server_routine`, `_CSSeed_server_routine`, `_FileIDTreeStorageServer_server_routine` **[decompiled]**.
Request/reply layouts are standard MIG (x86_64; reply id = id + 100; NDR at 0x18 of a simple reply, return code at 0x20).  Messages to a session go to the **session port** (the one ServerCheckin returns); `msgh_local_port` selects the session.

| subsystem | ids | routines |
|---|---|---|
| SharedCacheSession | 10010-10019 | GetSessionUID, CreateCacheableFromFrameworkSymbol, CacheableFlushCache, CacheableGetData, ...WithStringKey, ...WithDomains, CacheableControl (x3), FindService |
| SharedCache | 10050-10054 | ServerCheckin, ServerStatus, SCSessionUniverseMapSharedSegment, ...Disconnect, ...InitializeConnection |
| CSSeed | 13004-13008 | DebugSeedService, InitializeSeedService, CreateSeedIndexFromName, IncrementSeed, WriteSeed (string: "CSSeed is not implemented in coreservicesd; cf DISABLE_SERVERSIDE_CSSEED") |
| FileIDTreeStorageServer | 17020-17039 | Get/ResetCurrentFModWatchEventID, GetBootGUID, InitService, GetVRefNumForDevice, GetVRefNumForMountPath, InitVCBFields, SyncVolumeInfo, SetVolumeCapabilities, SetVolumeSupportedAttributes, SetVolumeEncodingsMask, ChangeVolumeFlags, GetByRelativePath, SetNodeType, SetEntryValence, UpdateDirCache, BeginTransaction, EndTransaction, AddEnumerationCacheEntry |

Tables read from the subsystem structs (`routine` = stub, request argc, max reply size): 10050 reply 56, 10051 reply 60, 10052 reply 40, 10053 reply 40, 10054 reply 48, 10019 request 300 / reply 40, 17025 request 40 / reply 44, 17024 request 36 / reply 40.

### Layouts decoded (request offsets from the message start)
- **10050 ServerCheckin**: request = header only (0x18) + audit trailer.  Reply (complex, size 0x38): count 1 @0x18; port descriptor @0x1c (the session port, MAKE_SEND) ; NDR @0x28; **0x30 = u32 session options (0x10002 for a server session: constant passed to `SCSession::SCSession` by `SCServerSession`'s constructor)**; 0x34 = byte 1 when a session exists.  The session is looked up or created for the caller's **euid** (`SCSession::sessionForUID`, `CreateSessionForUID(port, uid)` with a new receive right); `getpwuid(uid)` failing is only logged.
- **10010 GetSessionUID**: request 0x24 (int @0x20); reply 0x28: uid @0x24 (0 if the port has no session).
- **10019 FindService**: request 300: int @0x20, NUL-terminated name[256] @0x24, ints @0x124 (version) and @0x128; reply 0x28: @0x24 = 0 when `SCSession::findOrCreateService(name, version)` returned a service, -50 (0xffffffce) when not.  The services come from `sSCKnownSKPlugins` (name -> init function; plug-in info size 0x98, version at +0x94; `version 0` is allowed, a different version fails); `FileIDTreeStorage` is one.
- **10052 MapSharedSegment**: request 0x28 (uid @0x20, size 0x20000000 @0x24); reply 0x28, byte @0x24: 1 on success.  Looks up the per-pid record (`SCSessionUniverseFindPIDRecordByUID`), `__SCMapSharedSegment`; failure: syslog "FileIDTree: mapping segment for 0x%x running as %d failed with error %d" and flag 0.
- **10053 Disconnect**: request 0x24 (uid @0x20); reply 0x28, byte @0x24.
- **10054 InitializeConnection**: request complex 0x38: one port descriptor @0x1c (the client's **task identity token**, disposition COPY_SEND), NDR @0x28, uid @0x30, flags @0x34 (bit 4 set: the port is taken as a task port without upgrade); reply 0x30: u64 client address of the universe @0x24, byte @0x2c.  It checks the audit token against the requested uid (euid or uid equal, or 0), `task_identity_token_get_task_port`, the per-process list `gProcessList`, `_SCSessionUniverseByUIDAcquire(uid)`, `__SCShareUniverse(universe, pid, uid, token, flags)`; any failure: address 0, flag 0 (still KERN_SUCCESS).
- **10051 ServerStatus**: complex request 0x38 (one OOL descriptor, type byte @0x27 == 1, size @0x28 == count @0x34); reply 0x3c (descriptor @0x1c, count @0x34, flag byte @0x38); a bad request: -300.  Data only when the caller's euid or ruid is 0, else flag 0; arguments of 0x2000 bytes or more are not copied.  With `-extended`: an XML plist (`pid`, `ctMsgs`, `lastMsgs`, `server`, `system`, `sessions`); else the text `Server pid: %d, %d session messages` + `SCServerSession::dump`; `-all`/`--all` adds one block per session and the universe dump; `-msgs` adds the last messages.
- **17025 GetVRefNumForDevice**: request 0x28 (two ints @0x20/@0x24), reply 0x2c (two ints @0x24, @0x28).  **17024 InitService**: request 0x24, reply 0x28 (byte @0x24).
- Unknown ids: **no reply** (the caller's send-once right is destroyed; the kernel sends MACH_NOTIFY_SEND_ONCE, id 71, to the caller) **[captured: id 9999 gives id 0x47 on Apple's]**.

### The universe (decompiled and compared with Apple's daemon, 2026-12-23)
Evidence: **[decompiled]** CarbonCore 26.7.2 (Ghidra headless, functions named below), **[probe]** `csd-univ` (d/darwin/coreservicesd) connects like CarbonCore does and prints the memory it gets, run against Apple's daemon and ours on the lab VM.

**Memory model** (`__SCCreateUniverse`, `__SCUniverseAllocateEntry`, `__SCUniverseReserveEntriesInSegment`, `_GetDomainBlockSize`, `__SCUniverseGetAmountOfEntriesForSegment`).  Everything the clients see is memory of the server, shared read-only.
It is cut into 4 domains of blocks of 8, 0x40, 0x200 and 0x1000 bytes; a domain has up to 64 segments, segment `s` has `512 << min(s, 14)` blocks (allocated on first use).  An entry is named by a 32-bit
reference `domain << 29 | segment << 23 | index`; 0 is "none" (the session root entry has index 0 of domain 0 and is found through the header, not through its reference).  An allocation of `size` bytes takes
`ceil(size / block)` blocks of the domain with the least waste (fewer than 32 blocks, a later domain wins a tie; 0x4000 bytes and more: domain 3, pages).  A segment has `{free, hint, bitmap}` (16 bytes, in the allocation table).
One block: first clear bit from the hint; several: the first run of clear bits from the hint (`ReserveEntriesInSegment`).

**The server's tables**: the root table (4 x 64 x 8 bytes, server addresses of the segments) and the allocation table (4 x 64 x 16 bytes) are in segment 0 of domain 3 (blocks 0..3 and block 4: the allocation
table has the reference `0x60000004`, as in Apple's).  Observed on a lab VM: Apple's daemon cannot share that 2 MB segment into a client on darwinator (the client's copy of the pointer stays at its offset, `0x4000`; nobody reads it).

**The client**: request 10054 (token, uid, flags 3 or 7: bit 0 = 64-bit pointers, bit 1 = native byte order, bit 2 = the port is an identity token) allocates a header page `H` (0x44 bytes used) and a per-client table of 0x800 bytes in the universe
(reference `0x40000000`: domain 2, segment 0, index 0 for the first client), shares both with the client and answers the client address of `H`.  `H` is the client's copy of the universe object:
`+0x00` the client address of its own segment table (client addresses of the segments it has mapped: `[domain * 64 + segment]`), `+0x08` the allocation table, `+0x10` its reference (u32), `+0x18` the client address of segment 0 of domain 0
(= the session root entry), `+0x28` 0, `+0x2c` 1, `+0x38` 0x44, `+0x40` uid.  CarbonCore writes its handler table into `H+0x30` itself, so `H` is mapped writable.
A segment that is not in the client's table is asked for with 10052 (uid, reference): the server shares the segment (`mach_make_memory_entry` + `mach_vm_map` into the client's task, read-only) and stores the client address in the table.
10053 releases the connection of the caller for a uid.  The server remembers one connection per (pid, uid); a second 10054 replaces it.

**Session root entry** (0x14 bytes, domain 0 index 0, allocated first): `+4` = reference of the FileIDTree root.
**FileIDTree root entry** (0x5c bytes, 12 blocks of domain 0, `_FileIDTree_GetRootEntryInternal`): `+0x00` and `+0x24` are two node-id trees (0x24 bytes each: depth in the low 3 bits of word 0, one top node per depth, `[8]` the top node
with bit 31 set; nodes are 0x40 bytes = 16 references, a key is read 4 bits at a time, `_FSNodeEntry_GetNodeIDMasterReference`); the first tree maps volume reference numbers (key `-vref`) to volume records, the second maps device ids
(`f_fsid.val[0]` of the mount) to volume records; `+0x48` first volume, `+0x4c` last volume, `+0x50` last volume reference number given (100), `+0x54` the FSEvents id (8 bytes).
**Volume record** (0x15c bytes, 6 blocks of domain 1; `_FSNode_VolumeMounted`): `+0x08` previous, `+0x0c` next volume; `+0x10` `0x00800002`, `+0x1c` 1; `+0x28` the volume's own node-id tree (node 1 = the volume);
`+0x4c`.. the shared device info (0x110 bytes, `_FSNode_SetFSSharedDeviceInfo`): `+0x4c` volume reference number (given on the first 17025 / 17026: `-100` for "/", the next free one else),
`+0x50` `random()`, `+0x54` volume name (string reference, set by 17027), `+0x58` the statfs copy (`_SetSharedStatFSBuffer`: bsize .. fssubtype, fstypename, references of the mount-on and mount-from strings at `+0xb0` and `+0xb4`,
block counts rescaled to 16 bits at `+0xb8`, the device id at `+0xc0`), `+0xc4` 2 (3 after 17027), `+0xe4` the capability word, `+0xe8` the supported attribute sets (40 bytes), `+0x110` flags, `+0x114` media type ('hdsk' from IOKit),
`+0x144` the volume UUID, `+0x154` the pathconf file-size bits.  The capability word (`_GetVolumeCapabilitiesByMountpointWithStafFSBuffer`, vectorised: ported term by term) and the two bitmaps
(`GetValidFSCatalogInfoBitmapFromVolumeAttrs`, `GetValidFSVolumeInfoBitmapFromVolumeAttrs`) come from `getattrlist` of the mount point.  On a paired boot volume (`VOL_CAP_FMT_VOL_GROUPS` on "/") the record of "/" takes the data
volume's statfs flags and probes `/System/Volumes/Data`, which gets no record of its own.  Strings are entries of their own (`_CSUniverseMakeStringFromCString`).

**System universe and user universes**: the volumes are read from the mounts (`getmntinfo_r_np`; not `autofs`, `volfs`, `fdesc`, `devfs`; the later mount of a mount point wins) into the universe of uid 0 at the start of the daemon;
the universe of any other uid is made from the records of the system universe (`_FSNodeServer_SyncWithSystemUniverseInternal`, `_FSNode_CopyFSSharedDeviceInfo`: the same bytes, strings copied, the reference number kept).  Mounts and unmounts
arrive as notify ports (`com.apple.system.kernel.mount`, `.unmount`, `.mountupdate`) and a DiskArbitration listener; `/dev/fsevents` gives the event id of `+0x54`.

**Compared with Apple's daemon** (`csd-univ` against both, same VM, "/" only): session root entry, FileIDTree root entry (0x5c bytes, all trees and references), and the volume record are **byte for byte equal** except for these fields, which Apple fills
from IOKit, DiskArbitration and the first 17027: `+0x18` (the volume's root node, 0x1a), `+0x54` (volume name reference), `+0xc4` (3), `+0xcc`..`+0xdc` (creation and backup date), `+0x110` bits `0x10000004` and `+0x114` ('hdsk'),
`+0x124`.. (signature 0x4244, 0x6375), `+0x13c` (icon strings), and the f_flags of the statfs copy (Apple's process sees `0x4480d001`: read-only + snapshot, ours `0x0480d000`).

**Node entries** (0x28 bytes; added 2026-12-23, `_FSNodeEntry_AddChild`, `_FSNodeEntry_FindChildByName`, `_FileIDTree_GetChildIDFromNameInternal`, `_FSNodeEntry_GetByRelativePath`): `[0]` name hash | length (`_CalculateHashValue`: length, then 4 bytes at a time
`h = b3 + b2*0x101 + b1*0x10201 + b0*0x1030301 + h*0x4060401`, the tail `h = b + h*0x101`; names over 0x60 bytes: three 32-byte samples (start, middle, end); case-insensitive volumes hash the lower-cased ASCII), `[1]` name reference (no terminator), `[2]` / `[3]` previous /
next entry of the directory (sorted by `[0]`), `[4]` flags (type in the low 3 bits: 2 = directory made on the way; `0x10000000` ASCII hash, `0x40000000` case-sensitive volume), `[5]` reference of the volume record, `[6]` first child (the volume record is the entry of node 1: its `+0x18` is the root
directory, id 2), `[7]` file id, `[8]` time, `[9]` valence.  File ids: the system universe counts from the volume record's `+0xc4` (2 for the root directory, at least 0x10 below it); a user universe asks the system universe.  The node-id tree of the volume (`+0x28`) maps id -> entry.
A directory of more than 16 entries becomes a tree by the nibbles of the hash (below).  Not ICU: hashes and comparisons of names with non-ASCII bytes differ from Apple's.
**Routine ids** (scanned on Apple's daemon, header-only requests: the subsystem is 17000-17039): 17020 GetCurrentFModWatchEventID (reply 0x2c, a u64 id), 17021 ResetCurrentFModWatchEventID (request 0x28), 17023 GetBootGUID (reply 0x68), 17024 InitService, 17025 GetVRefNumForDevice,
17026 ForMountPath, 17027 InitVCBFields (name count includes the NUL), 17028 SyncVolumeInfo, 17029 SetVolumeCapabilities, 17030 SetVolumeSupportedAttributes, 17031 SetVolumeEncodingsMask, 17032 ChangeVolumeFlags, 17033 GetByRelativePath, 17034 SetNodeType, 17035 SetEntryValence,
17036 UpdateDirCache, 17037 BeginTransaction, 17038 EndTransaction, 17039 AddEnumerationCacheEntry; 17019 and 17022 answer a header-only request with success (reply 0x24).  CSSeed (13004-13008): every routine returns KERN_FAILURE (5).
**Volume record fields set by the first 17027**: `+0x54` volume name, `+0x18` root directory entry, `+0xc4` 3 (next file id), `+0xcc` creation + backup date, `+0x124`..`+0x12c` signature fields, flag `0x10000000`.  `statfs` flags of the root record are the root's own (`0x4480d001`, read-only + snapshot): measured on a Mac VM
(`sf.c`: "/" `4480d001`, "/System/Volumes/Data" `04909000`) and on the lab VM (identical), so darwinator's statfs needs no change.  IOKit / DiskArbitration fields (`_FSNode_FillIOKitProperties`): interconnect `Internal` 4 / `External` 8, ejectable 3, removable 2, disk image 0x20, media type 'hdsk' at `+0x114`, the icon strings (`IOMediaIcon` -> `IOBundleResourceFile`, `CFBundleIdentifier`) at `+0x13c` / `+0x140`, `0x4000` when DiskArbitration says the media is encrypted.

### The 42 routines: status (2026-12-23, second round)
| id | routine | state |
|---|---|---|
| 10010 | GetSessionUID | done, same words as Apple's |
| 10011, 10012 | CreateCacheableFromFrameworkSymbol, CacheableFlushCache | factory 6 served (below); the others answer "no such cacheable" (no handle / -50); the factories Apple's daemon has are `ComponentMgr` (0), `CLVCacheable` (3) and `FSReservation` (6); the wire of 10011 is {process options, factory id, name[256]} |
| 10013-10018 | CacheableGetData (+WithStringKey, +WithDomains), CacheableControl (x3) | done for a handle that names no cacheable (the only one ours gives): complex reply with 1 (3 for the Domains forms) empty out-of-line buffers, zero counts, status -50, as captured from Apple's |
| 10019 | FindService | done for `FileIDTreeStorage` and `CSSeed`; Apple's table `sSCKnownSKPlugins` has more names (not listed) |
| 10050 | ServerCheckin | done |
| 10051 | ServerStatus | done (subset: no per-session dumps) |
| 10052 / 10053 / 10054 | map segment, disconnect, initialize connection | done for flags 3 and 7 (x86_64 clients) |
| 13004-13008 | CSSeed | done: KERN_FAILURE after the size check, as Apple's |
| 17020, 17021, 17023, 17019, 17022 | FModWatch id (`/dev/fsevents`), Reset, BootGUID, two header-only no-ops | done |
| 17024-17026 | InitService, GetVRefNumForDevice, ForMountPath | done |
| 17027 | InitVCBFields | done (volume name, root node 2, dates, signature fields) |
| 17028-17032, 17034, 17035 | SyncVolumeInfo, SetVolumeCapabilities, SetVolumeSupportedAttributes, SetVolumeEncodingsMask, ChangeVolumeFlags, SetNodeType, SetEntryValence | done |
| 17033 | GetByRelativePath | done (one chain per directory) |
| 17036, 17037, 17038, 17039 | UpdateDirCache, BeginTransaction, EndTransaction, AddEnumerationCacheEntry | done (layouts and behaviour below) |

Real client test (`csd-capi`, Apple's CarbonCore against our daemon in one process, CORESERVICESD_SERVICE_NAME + bootstrap_register2, 2026-12-23): `FSPathMakeRef` of "/", "/System", "/System/Library/CoreServices", "/usr/bin/true", "/tmp" and of paths that do not exist, `FSGetVolumeInfo` index 1..3 and `FSGetCatalogInfo` give the same answers as the Mac's coreservicesd on the same machine (diff of `csd-capi` output, all equal).  On the APFS-like volumes of darwinator CarbonCore takes file ids from the file system (persistent ids), so these calls reach the node entries only through 17027; the entries are checked through `csd-univ` (17033 then a walk of the chains).

### FSReservation (cacheable factory 6), done 2026-12-29
Evidence: **[decompiled]** CarbonCore 26.7.2 `FSReservationCacheable::{ProcessAcquireRequest, ProcessRelinquishRequest, CheckForExistingReservation,
AddReservationToSet, clientDetached}`, `FSReservationAcquire`, `FSReservationRelinquish`, `__scsclient_CreateCacheableFromFrameworkSymbol`,
`__scsclient_CacheableControl`; **[test]** `d/darwin/coreservicesd/csd-resv.c`, identical output against the Mac's daemon and ours (lab VM).

* 10011: request 0x128 (process options @0x20, factory @0x24, name[256] @0x28); reply 0x28, handle @0x24 (0: no such cacheable).
* 10016: request 0x44, one out-of-line descriptor @0x1c, handle @0x38, command @0x3c, length @0x40; reply 0x3c, one out-of-line descriptor @0x1c,
  its length @0x34 (must equal the descriptor's), status @0x38.
* Command 1, acquire: `PackedFSReservationInfo`, big-endian words: kind @0 (3 = a path, the only kind `FSReservationAcquire` sends; 1 and 2 carry an
  FSRef), type @4, total length @8, path length with NUL @0xc, 0 @0x10, property list length @0x14, path @0x18.  Success: 8 bytes, the id (Apple's is
  the server's object pointer).
* Command 2, relinquish: the 8 bytes; -50 for another length, -51 for an unknown id.  Other commands: -4.
* Type 1 is shared and conflicts with type 2; type 2 is exclusive and conflicts with both.  Paths compare literally.  A conflict is -47 with a binary
  property list `{kFSReservationPidArray: [pid, ...]}`, which the client returns as a CFError (NSOSStatusErrorDomain -47).  The asking process is not
  exempt.  A process's reservations go when it exits.
* The client checks the type (1 or 2) and a second acquire or relinquish of the same object itself (-50).

### Cacheables: CLVCacheable, ComponentMgr, and the directory tree (2026-12-29; [decompiled] 26.7.2, [captured] Mac VM)
**Requests** (10012-10015): {header, NDR, process options @0x20, **handle @0x24**, command @0x28}; CacheableGetData is 0x2c bytes and needs the audit trailer.  The 10011 reply carries the handle @0x24 (0 = none).  Apple's daemon **exits** (launchd restarts it) when a GetData names a handle it does not know **[captured]**.  Factories of `SCSession::createCacheable`: 0 ComponentMgr, 3 CLVCacheable, 6 FSReservation, others none.

**CLVCacheable** (3): GetData command 1 gives the table (status 0; -108 without a table; -50 for another command); Control -417; Flush rescans.  `ScanForGnomes`: `/System/Library/Frameworks/*.framework/Versions/Current/Resources/Info.plist` (and `Info-macos.plist`), then the `Versions/A` sub-frameworks of Carbon, CoreServices and ApplicationServices; the `CarbonLazyValues` dictionaries.  Table (big-endian): u32 keys; {u32 key string, u32 offset, u32 count} per key; u32 string pool offset; values {path, name, type (0 string, 1 number), value}; the pool (offset 0 `<<MISSING>>`).  Ours is **byte for byte** the table CarbonCore and Apple's daemon give (9618 bytes on 26.7.2).

**ComponentMgr** (0): with no handle the client's `_registerSystemComponents` registers **no system component** (it does not scan by itself).  Command = (platform code - 5) << 28 | what; code 8 = x86_64, 9 = arm64.  10015 command 0 (component records) and 1 (file references) answer three out-of-line arrays (system, local, user; reply 0x64: descriptors @0x1c/0x2c/0x3c, NDR, counts @0x54, status @0x60); 10013 command 2 the user's directory dates.  10016/10018 command 3 push the client's user arrays: when the dates of its user directories differ (`_didComponentDirectoryChange`), the client scans them (`~/Library/Components`) and calls ControlWithDomains with command `platform | 3` (10018 request 0x6c bytes: three out-of-line descriptors at 0x1c/0x2c/0x3c = records, file references, dates; NDR; options 0x54, handle 0x58, command 0x5c, three sizes 0x60-0x68). The reply is that of GetWithDomains command 0 (system, local, user). Apple's daemon accepts command 3 with platform code below 5 and answers -50 to the others; ours does the same and keeps the arrays per uid and platform. An array: {u32 seed, count, room, entry size} + room, big-endian; records 228 bytes (room 64), file references 2308 (room 16), dates 8 (room 3).
Record: `+0` 'thng'/'thga', `+4` resource id, `+6`/`+0xa` trailing extension, `+0xc` code type, `+0x10` code id, `+0x14` platform, `+0x18` registry id = platform << 20 | domain (0x10000000 system, 0x20000000 local) | file index, `+0x1c` description (type, subtype, manufacturer, flags of the platform entry, mask), `+0x30` version, register flags, icon family, `+0x3a` name, `+0x40` icon, `+0x46` info (type, id).  A 'thng' needs `componentHasMultiplePlatforms` (register flags bit 3) and an entry of the client's platform.
File reference: `+0` index, `+4` 1 for a bundle, `+8` length of the flattened FSRef, `+0xc` bundle identifier[256], `+0x10c` flattened FSRef.  Every bundle gets one, with resources or not.
**Flattened FSRef** (`__FSFlattenFSRef`): {u32 size, 'fsrf', 0x51 bytes of swapped FSRef fields, mount point} on volumes with persistent ids, else {u32 size, 'path', path}; `__FSUnflattenFSRef` reads both.  Ours writes the 'path' form.
Compared on the Mac: 54 of 54 records identical to Apple's (registry ids compared through the file they name: the index follows the directory order), and Apple's CarbonCore gives identical `FindNextComponent` output from either daemon.

**Directory tree** (`_InsertEntryInChildrenTree`, `_FSNodeEntry_FindChildByName`, `AddChild`): entry `+0x18` = first entry of the chain, or reference | 0x80000000 = a node of 16 references indexed by `(hash >> (28 - 4 * depth)) & 0xf`; a slot splits when more than 16 leading entries share the prefix, depth <= 7; a node slot holds the first entry of the directory's one chain with that prefix.  40 names (30 + 10 equal hashes) give the same tree from Apple's daemon and ours (`csd-univ SERVICE UID many`).  Removal from a split directory was not compared with Apple's.

## Captured: Apple's daemon vs `d/darwin/coreservicesd` (lab VM, 2026-12-15)
Same probe (`d/darwin/coreservicesd/csd-probe`) against both under a private launchd (names `com.pearos.t.csdA` for Apple's with `CORESERVICESD_SERVICE_NAME`, `com.pearos.t.csdO` ours): check-in (reply size 0x38, descriptor, 0x10002, flag), GetSessionUID, FindService (bogus name), Disconnect and an unknown id are identical word for word; FindService("FileIDTreeStorage") is -50 on Apple's here (its plug-in did not initialise in this environment, cause unknown) and 0 on ours (0 was seen earlier on pearOS with the full stack).
Not measured on the Mac VM: it was held by another agent (`/tmp/macvm.lock`) and the laptop had 3 GB available.

### Names with non-ASCII bytes (decompiled `_CalculateHashValue`, `_CompareNames`; checked against Apple's daemon)
ASCII names are lower-cased by a table; a name with any other byte is converted to UTF-16 (an ill-formed sequence becomes "?" and ends it, at most 255 units), lower-cased with `u_strToLower`
(locale: the identifier of `CFLocaleGetSystem`), converted back to UTF-8 and hashed over as many bytes as the original name has; such an entry has flag 0x10000000 clear.  Entries are compared
with `strncasecmp` (flag set), `memcmp` (case-sensitive volume) or `UCCompareTextNoLocale(0x1000008)`.

### Mounts
Apple: notify keys `com.apple.system.kernel.mount/unmount/mountupdate` and DiskArbitration, then `_FSNodeServer_SyncAllUniverses`; an unmounted volume record is unlinked from the list and
from the device and volume-reference trees.  Ours: the kqueue filter `EVFILT_FS` (every fflags bit) wakes the request loop, which does the same.

### Enumeration cache and transactions (decompiled; same answers as Apple's daemon, `csd-univ SERVICE UID PATH tx`)
Requests (offsets from the message start): 17036 complex 0x44 {OOL name, uid 0x34, vref 0x38, directory id 0x3c, count 0x40}; 17039 complex 0x48 {OOL data, uid, vref, directory id, value 0x40,
count 0x44}; 17037 0x4c + the two padded strings {uid 0x20, word 0x24, vref 0x28, id1 0x2c, offset 0x30, length 0x34, name1 0x38, id2, offset, length, name2, max1, max2}; 17038 0x28
{transaction id 0x20, result 0x24}.  17036/38/39 reply 0x28 with a flag byte at 0x24.  17037 reply 0x58: two OOL paths (below the volume's root directory), transaction id 0x44, the two
counts, "name exists" 0x50, success 0x54.  Ending with result 0 applies the rename / move / delete to the node entries of every universe the process is connected to and keeps the record;
another result drops it.  The enumeration cache is a chain at +0x138 of the volume record of {pid, directory id, value, data, next}.
