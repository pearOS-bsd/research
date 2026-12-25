#!/usr/bin/env python3
"""ut_devtags.py TABLE.json [CORETYPES.bundle]: adds to the uniform type table the tags `lsregister -dump` does not give whole: the device
model codes ("model", with the "@ECOLOR=" enclosure colours) and the Bluetooth vendor:product pairs ("bt"), read from the Info.plist
files of CoreTypes.bundle of the reference Mac, and fills in the descriptions the dump left empty. Run on the Mac; the table is rewritten in place."""
import glob, json, plistlib, sys

table = json.load(open(sys.argv[1]))
bundle = sys.argv[2] if len(sys.argv) > 2 else "/System/Library/CoreServices/CoreTypes.bundle"
classes = {"com.apple.device-model-code": "model", "public.bluetooth-vendor-product-id": "bt"}
types = {t["uti"]: t for t in table["types"]}
count = described = 0
files = [bundle + "/Contents/Info.plist"] + sorted(glob.glob(bundle + "/Contents/Library/*/Contents/Info.plist"))
for path in files:
    info = plistlib.load(open(path, "rb"))
    for decl in info.get("UTExportedTypeDeclarations", []) + info.get("UTImportedTypeDeclarations", []):
        t = types.get(decl.get("UTTypeIdentifier"))
        if not t:
            continue
        if t.get("desc") is None and isinstance(decl.get("UTTypeDescription"), str):
            t["desc"] = decl["UTTypeDescription"]
            described += 1
        for cls, key in classes.items():
            values = decl.get("UTTypeTagSpecification", {}).get(cls, [])
            for v in [values] if isinstance(values, str) else values:
                have = t["tags"].setdefault(key, [])
                if v not in have:
                    have.append(v)
                    count += 1
json.dump(table, open(sys.argv[1], "w"), ensure_ascii=False, separators=(",", ":"))
print(described, "descriptions and", count, "tags added from", len(files), "property lists")
