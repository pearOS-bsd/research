# RunningBoard wire (macOS 26.7.2)

This is what pearOS's runningboardd (`d/darwin/runningboardd`) has to answer. Captured on the Mac VM with lldb on the clients, a raw XPC client (`tools`: rblookup.c), and `log stream`.

## Transport
* XPC Mach service `com.apple.runningboard` (and `com.apple.runningboard.resource_notify`).
* Request: `{rbs_selector: "<selector>", rbs_argument_0: <obj>, ...}`.
* Objects use the BSXPC coding: `{bsx_class: "<Class>", <ivar>: <value>, ...}`.
* Archived objects use `bsx_archive` (an NSKeyedArchive) and are referenced by `{bsx_index: "<key>"}`.
* Reply: `{"return-value": <obj>}`. On an error: `{bsx_archive: <NSError archive>, __RBSXPCError__: {bsx_index: "<key>"}}`.

## handshakeWithRequest:
The reply is `RBSHandshakeResponse{success-keys, success-values, fail-keys, fail-values, _handle}` with:
```
_handle = RBSProcessHandle{_codedHandle{
  bsx_archive  (NSKeyedArchive of BSAuditToken, the token under the key used in _bsAuditToken),
  _identity, _pid, _bsAuditToken{bsx_index}, _data (pid << 32 | a sequence),
  _bundle RBSProcessBundle{_executablePath}, _executablePath}}
```
* **A launchd job:** `RBSOSServiceProcessIdentity{_pid 0, _type 2, _jobLabel, _auid}`. `-[RBSProcessHandle hasConsistentLaunchdJob]` is then YES, and FrontBoard allows scene reconnection: the assert "workspace ... does not support reconnect" otherwise.
* **Any other process:** `RBSOpaqueProcessIdentity{_pid, _auid, _description "anon<name>(uid)"}`.

## lookupHandleForPredicate:error:
* Request: `rbs_argument_0 = RBSProcessPredicate{_predicate: RBSProcessIdentifierPredicate{_identifier: RBSProcessIdentifier{_pid}}}`.
* Reply: `return-value` = the RBSProcessHandle of that pid, coded as in the handshake.
* The Mac's daemon refuses a client without `com.apple.runningboard.process-state`: `RBSServiceErrorDomain` code 1, "Client not entitled", key `RBSEntitlement`. pearOS answers every client.
* FrontBoard in ControlCenter asks for it for the process of a client scene.

## acquireAssertionWithDescriptor:error:
* Refused on the Mac without `com.apple.private.runningboard.roles`: "originator doesn't have entitlement com.apple.private.runningboard.roles".
* **Not refused for the domain `com.apple.webkit`** (2026-12-18, Mac VM 26.7.2, an unsigned test program with `DYLD_INSERT_LIBRARIES` = `tests/webkit/calayerhost/xpclog.c`, which prints every `rbs_selector` request and its reply): a `WKWebView` in a plain program takes, for its own processes, `acquireAssertionWithDescriptor:error:` with
  `rbs_argument_0 = RBSAssertionDescriptor{explanation: "WebProcess Foreground Assertion" | "GPUProcess Foreground Assertion" | "NetworkProcess Foreground Assertion" | "Jetsam Boost", attributes: [RBSDomainAttribute{domain: "com.apple.webkit", name: "Foreground" | "Background" | "BoostedJetsam"}], target: RBSTarget{processIdentifier: RBSProcessIdentifier{_pid}}}`.
  The reply is `{"return-value": RBSAssertionIdentifier{clientPid: int64 (the caller), serverPid: int64 (the daemon's pid), count: int64 (177, 178, ... the daemon's running number)}}`.  Invalidation is a `void_*` call (empty reply).
* pearOS grants the descriptors whose attributes are ALL domain `com.apple.webkit` (`d` `feat/rbs-webkit-assertions`) and sends the refusal for every other one.  Before that, WebKit's `ProcessThrottler` saw every assertion fail (`Error acquiring assertion ... roles` 72 times in one run), treated its WebContent / GPU / Networking processes as suspended, froze their layer trees, and no page was ever drawn.
* Real ControlCenter has the entitlement. Its FrontBoard workspace assertions ("FBWorkspace (BG-Active[40])", "com.apple.frontboard.after-life.interrupted") log failures on pearOS. They have not been seen to block anything.

## executeLaunchRequest:error:
* Request: `rbs_argument_0 = RBSLaunchRequest{_context: RBSLaunchContext{_identity, _explanation "FBProcess", _requiredExistingProcess: RBSProcessIdentifier{_pid}, _managedEndpointLaunchIdentifiers ["com.apple.frontboard.workspace-service"], ...}}`.
* FrontBoard sends it for the process of a client scene. The process exists already.
* Reply keys, as `-[RBSConnection executeLaunchRequest:]` reads them (disassembled):
  * `return-value`: the RBSProcessHandle;
  * `assertion-identifier`: only when the request had attributes;
  * `managed-endpoint-by-launch-identifier`: the managed endpoints.
* pearOS gives the handle of the existing process. Starting processes is launchd's job.

## saveEndowment:withError:
* `return-value` is read as an NSNumber (`boolValue`). pearOS answers `true`.

## The whole protocol (2026-12-24, rbcli + rbxl.dylib in d/darwin/runningboardd/test)
Selectors on the wire (argument 0 unless said): `lookupHandleForPredicate:error:`, `lookupHandleForKey:error:` (int64 = the handle's `_data`), `lookupProcessName:error:` (int64 pid), `statesForPredicate:descriptor:error:` (predicate, RBSProcessStateDescriptor), `void_subscribeToProcessStateChangesWithConfiguration:error:`, `async_unsubscribeFromProcessStateChangesWithIdentifier:` (int64, no reply), `subscribeToProcessDeath:error:`, `acquireAssertionWithDescriptor:error:`, `async_invalidateAssertionWithIdentifier:` (no reply), `void_invalidateAssertionWithIdentifier:error:`, `assertionDescriptorsWithFlattenedAttributes:error:`, `executeTerminateRequest:identifier:error:`, `limitationsForInstance:error:`, `lastExitContextForInstance:error:`, `hostProcessForInstance:error:`, `infoPlistResultForInstance:forKeys:error:`, `isIdentityAnAngel:withError:`, `preventLaunchPredicatesWithError:`, `busyExtensionInstancesFromSet:error:`, `identifiersForStateCaptureSubsystemsWithError:`, `captureStateForSubsystem:error:`, `lookupPortForIdentifier:error:`, `void_intendToExit:withStatus:`.

Daemon to client: `async_observedProcessStatesDidChange:completion:` (array of RBSProcessState), `async_processDidExit:withContext:` (identifier, RBSProcessExitContext), `async_assertionsDidInvalidate:withError:` (array of identifiers, `{bsx_index}` into the message's `bsx_archive`).

* **Handle `_data`**: bit 62 must be set, else `-[RBSProcessHandle initWithRBSXPCCoder:]` leaves the handle "inert" (no instance, pid -1). Later messages refer to a sent handle as `{"&": _data}`; the client fetches it with `lookupHandleForKey:` when it no longer has it, also for a dead process.
* **Paths** (`_bundle._path`, `_identifier`, `_executablePath`) only for a process whose executable is in a bundle.
* **Entitlements**: `com.apple.runningboard.process-state` (handles, states, monitors, ports, names), `.terminateprocess`, `.statecapture`, `.listallassertions`; assertions need `com.apple.private.runningboard.roles`, except the domain `com.apple.webkit` when the originator or the target has `com.apple.runningboard.assertions.webkit`.
* **Errors** are `{bsx_archive, __RBSXPCError__: {bsx_index}}`; NSKeyedUnarchiver also reads an XML archive.

Not covered: extension/XPC-service replies, the effect of attributes on scheduling, the domain rules of /System/Library/RunningBoard.
