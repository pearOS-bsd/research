# sharedfilelistd: protocol and files (macOS 26.7.2, 25G332)

Sources: the Mac VM (protocols and `NSXPCInterface` classes of the running framework, archives of its objects, the
`ListConfigurations` resources, the store files before and after each call), zword decompiles of SharedFileList.framework,
disassembly of the daemon. No Apple file is stored here.

## Service

Mach service `com.apple.coreservices.sharedfilelistd.xpc` (LaunchAgent), NSXPC, protocol `SFLServiceProtocol`, 11 methods
(declared in `CoreServices/SharedFileList/SFLWire.h`). Classes on the wire: `_SFLItem` (coder keys `uniqueIdentifier`,
`name`, `bookmark`, `properties`, `seed`), `_SFLList` (`identifier`, `items`, `properties`, `seed`), `SFLResolveResult`
(`url`, `stale`, `error`).

## Store

`~/Library/Application Support/com.apple.sharedfilelist/<identifier>.sfl4`, per application
`ApplicationRecentDocuments/<bundle id, lower case>.sfl4`: `NSKeyedArchiver` of a plain dictionary
`{items: [{uuid, Bookmark, visibility, CustomItemProperties, Name?}], properties: {...}}`.

## Behaviour

* Insert finds an existing item by identifier or by bookmark target. It is moved (the new index is one less when the old
  one was before it), properties are merged (`NSNull` removes), name and bookmark replaced, seed raised. A new item has
  seed 1. The list's `itemPropertyOverrides` are applied; recent lists are cut at the end to `MaxAmount` (10).
* Removing an item property: the client sends the properties without the key, the daemon merges, so the stored value
  stays while the caller's copy no longer has it.
* Only sandboxed clients are restricted.
* Item ID: the first 4 bytes of the UUID. `kLSSharedFileListItemBeforeFirst` is 1, `Last` is 2. Move and remove of an
  unknown item answer -50, a failed property write -10810.
* After a change: distributed notification `com.apple.sharedfilelist.change` (object: the list identifier, userInfo
  `originatorAuditToken`, deliver immediately); `com.apple.sharedfilelist.launch` when the daemon starts.
* Finder edits `FavoriteItems` when it is told of a change (adds `com.apple.finder.dontshowonreappearance`,
  `ItemIsHidden` = false); it does this with our daemon too.

## Login items

`SessionLoginItems`, `GlobalLoginItems`, `ManagedSessionLoginItems` are served by `BTMManager` of
BackgroundTaskManagement.framework (`+sharedSFLManager`, `fetchSFLItemsMatching:error:` with type value 3,
`addSFLItemWithURL:type:global:managed:error:`, `removeSFLItem:error:`, `updateSFLItem:error:`; notification
`BTMUserDataDidChangeNotification`). `LSSharedFileListRemoveAllItems` returns success and removes no login item.
