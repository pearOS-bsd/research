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
- **10051 ServerStatus**: complex request 0x38 (an OOL descriptor, byte @0x27 == 1, size @0x28 == @0x34), reply complex 0x3c with an OOL descriptor (`sLastData` cache).  Not decoded further.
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

### The 42 routines: status (2026-12-23)
| id | routine | state |
|---|---|---|
| 10010 | GetSessionUID | done, same words as Apple's |
| 10011-10018 | CreateCacheableFromFrameworkSymbol, CacheableFlushCache, CacheableGetData (+WithStringKey, +WithDomains), CacheableControl (x3) | **not done** (a per-session cache of framework data: `SCSession::findOrCreateCacheable`, `SCComponentsCacheable`); no reply, as for an unknown id |
| 10019 | FindService | done for `FileIDTreeStorage` and `CSSeed`; the table `sSCKnownSKPlugins` of Apple's has more names (not listed) |
| 10050 | ServerCheckin | done |
| 10051 | ServerStatus | **not done** (out-of-line status data, `sLastData`) |
| 10052 / 10053 / 10054 | map segment, disconnect, initialize connection | done for flags 3 and 7 (x86_64 clients); the 32-bit and byte-swapped variants of `__SCShareUniverse` are not |
| 13004-13008 | CSSeed (debug, init, create index, increment, write) | **not done** (Apple: "CSSeed is not implemented in coreservicesd") |
| 17020 / 17021 | Get / ResetCurrentFModWatchEventID | 17020 answers 0 (Apple: the FSEvents id of `/dev/fsevents`); 17021 not done |
| 17022 | GetBootGUID | done (a random version-4 UUID per run, one byte per word) |
| 17024 | InitService | done |
| 17025 / 17026 | GetVRefNumForDevice / ForMountPath | done (system and user universes; the volume reference number is given on first use) |
| 17027 | InitVCBFields | **not done**: needs the node entries (`_FileIDTree_GetChildIDFromNameInternal`, name hashes) |
| 17028-17032 | SyncVolumeInfo, SetVolumeCapabilities, SetVolumeSupportedAttributes, SetVolumeEncodingsMask, ChangeVolumeFlags | **not done** |
| 17033-17039 | GetByRelativePath, SetNodeType, SetEntryValence, UpdateDirCache, BeginTransaction, EndTransaction, AddEnumerationCacheEntry | **not done** (the node entries: `_FSNodeEntry_FindChildByName`, `AddChild`, `GetByRelativePath`, `FindByFileID`) |

Real client test (`csd-capi`, Apple's CarbonCore against our daemon in one process, CORESERVICESD_SERVICE_NAME + bootstrap_register2): the connection (10050, 10019, 10054, 10052) and 17025 work; `FSPathMakeRef("/")` then needs 17027 and fails with -36 (Apple's daemon: ok, `FSGetVolumeInfo` index 1: vref -100).

## Captured: Apple's daemon vs `d/darwin/coreservicesd` (lab VM, 2026-12-15)
Same probe (`d/darwin/coreservicesd/csd-probe`) against both under a private launchd (names `com.pearos.t.csdA` for Apple's with `CORESERVICESD_SERVICE_NAME`, `com.pearos.t.csdO` ours): check-in (reply size 0x38, descriptor, 0x10002, flag), GetSessionUID, FindService (bogus name), Disconnect and an unknown id are identical word for word; FindService("FileIDTreeStorage") is -50 on Apple's here (its plug-in did not initialise in this environment, cause unknown) and 0 on ours (0 was seen earlier on pearOS with the full stack).
Not measured on the Mac VM: it was held by another agent (`/tmp/macvm.lock`) and the laptop had 3 GB available.
