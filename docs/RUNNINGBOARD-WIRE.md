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
* pearOS sends the same refusal for now.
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

## Not served yet
Death monitoring and the state monitors. Unknown selectors are logged with the full request (`/var/log/runningboardd.log`).
