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

### The universe (not implemented in pearOS yet)
See LAUNCHSERVICES-WIRE.md section 11 (volume records, 0x15c per volume, `FSNodeServer_SyncSystemUniverseInternal`).  Server-side functions to decompile next: `__SCShareUniverse`, `__SCMapSharedSegment`, `_SCSessionUniverseByUIDAcquire`, `_FSNode_VolumeMounted`, `_FSNode_SetFSSharedDeviceInfo`, `_ServerFileIDTree_*` (17020-17039), `_scserver_ServerStatusWithResult_rpc`.

## Captured: Apple's daemon vs `d/darwin/coreservicesd` (lab VM, 2026-12-15)
Same probe (`d/darwin/coreservicesd/csd-probe`) against both under a private launchd (names `com.pearos.t.csdA` for Apple's with `CORESERVICESD_SERVICE_NAME`, `com.pearos.t.csdO` ours): check-in (reply size 0x38, descriptor, 0x10002, flag), GetSessionUID, FindService (bogus name), Disconnect and an unknown id are identical word for word; FindService("FileIDTreeStorage") is -50 on Apple's here (its plug-in did not initialise in this environment, cause unknown) and 0 on ours (0 was seen earlier on pearOS with the full stack).
Not measured on the Mac VM: it was held by another agent (`/tmp/macvm.lock`) and the laptop had 3 GB available.
