# Auto-offsets integration

> **AI-generated security research.** Owner device + Apple shipped firmware; coordinated
> disclosure. Target: iPhone 16e (`iPhone17,5`), iOS 27.0 RC `24A435`.

lara now loads offsets from the generated profile set produced by
`Ping-2o/ios-offsets-db` (`scripts/export_profiles.py`):

- **Runtime/bundled JSON profile**: `lara/offsets_profiles/<machine>-<build>.json`
  (lowercase), selected by `hw.machine` + `kern.osversion`. The profile must have
  `completeness.covered == completeness.total`, no `missing` entries, matching
  machine/build, all 68 `lara_offsets`, and the required `carrier_offsets` fields.
- **Compiled fallback**: `offsets_generated.m` (`lara_apply_generated_offsets`) plus the
  24A435 carrier offset table is used only when the bundled JSON is unavailable for exact
  `iPhone17,5` / `24A435`.
- **Fail-closed**: unknown/incomplete machine+build (e.g. `24A437`, `24C69`, fake build)
  is rejected by `lara_profile_init()`; `offsets_init()` exits before exploit setup.
  `lara_profile_selftest()` (`-rcdump3`) reports selected identity/source and
  `24A435=1 24A437=0 fakeMachine=0 fakeBuild=0 initFakeBuild=0 initFakeMachine=0`
  (the two `initFake*` calls exercise `lara_profile_init()` itself and return false).
- **Applied fields**: all 68 lara offset variables (thread/task/proc/ipc/vm_map/vnode/
  namecache/label), plus carrier offsets in `gCarrierOffsets` used by `libkrw.m` for the
  proc→filedesc→fileproc→fileglob→socket chain, socket queue/tail/flags, PTOV table
  addresses, and mbuf fields. 24A435 fallback matches the JSON profile.

## Syncing from ios-offsets-db

```bash
cd lara_port/lara
scripts/sync_offsets_profiles.sh /path/to/ios-offsets-db
# copies profiles/lara/*.json -> lara/offsets_profiles/
#        profiles/lara/offsets_generated.m -> lara/kexploit/offsets_generated.m
```

The app bundle contains the JSON profiles (Xcode synchronized folder resources). To
support a new build, generate a complete profile in ios-offsets-db and run the sync script
before building; incomplete builds remain fail-closed.

## Device verification (24A435)

- `-rcdump3`: `SLIDE_CACHE HIT/VERIFIED`, `SOCKET_CARRIER ACTIVE` using profile carrier
  offsets, `[offsets] selftest selected=iPhone17,5/24A435 source=bundled-json
  24A435=1 24A437=0 fakeMachine=0 fakeBuild=0 initFakeBuild=0 initFakeMachine=0`,
  `SOCKET_CARRIER DEINIT PASS queue_restored=1`, result 0.
- `-rctest -rctarget SpringBoard`: RemoteCall init OK, remote `getpid` match=1,
  remote `mmap` PASS, `VM_OBJECT_NULL` auto-fault, `remote_write64 wr=1` /
  `remoteRead64=0x4141414141414141 match=1`, `target alive=1`, original actions cleared,
  carrier deinit PASS.
- `-lifetest` background/foreground: synchronous teardown `SOCKET_CARRIER DEINIT PASS`
  and foreground re-init `SLIDE_CACHE HIT/VERIFIED` + `SOCKET_CARRIER ACTIVE` +
  synthetic RemoteCall switch; SpringBoard pid stable.
