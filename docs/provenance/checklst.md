<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# CheckLst independent implementation attestation

Date: 2026-11-09

Component: `skychart/upsi_checklst.pas`

I attest as the independent third-process implementer for T8.4 that I authored this replacement independently from the reviewed specification, its recorded original vector data and metadata, and the pinned public dependency API inputs listed below. The new implementation is licensed GPL-3.0-or-later, copyright 2026 catoastro contributors.

The initiating process established a deleted-source barrier before this process started by deleting the encumbered skychart source. I confirmed that the replacement target did not exist before writing it. A skychart directory was present; I did not enumerate or read its other contents. I did not restore any deleted file. I did not read another checkout, repository history, git objects, upstream catoastro/skychart application source, generated UnitParser adapters, test observer implementations, or other local application source. I did not use git show, log, cat-file, or any other git command.

The reviewed specification defines the compatibility names, signatures, inheritance, access rights and registration identity. Frozen observations were consulted as original behavioral evidence; the observer programs and runners were not read. Public APIs were consulted for compiler declarations, runtime registration and property-helper argument order, LCL member types, and plugin lifecycle. No expression was copied from a generated adapter. Control state, events, index validation, toggling and bulk operations are delegated to LCL CheckLst without additional storage or behavior.

## Reviewed and recorded local inputs

| Input | SHA256 |
| --- | --- |
| `docs/specs/checklst.md` | `cd6c1611575315849879112514170ce16a52d8717dbc90ba964f51eeaa4f1507` |
| `tests/checklst/original.json` | `475ce4655108a75d794a73c8ed438d27f83f8091f7f4c79fcec3af2ba790df2d` |
| `tests/checklst/before-script.txt` | `52b73dc388de4e7a0c627433b4ae09753f58680e420aa2d83a244e393930ef58` |
| `tests/checklst/before-bindings.txt` | `4c22f602d63d191e6fdf9e04f849b0898d8b3019fdd10812ca1b20d4f87fc868` |

## Public dependency inputs

All public files were retrieved over HTTPS from the specification-linked Lazarus commit `62c14a4d18c81f222127d42ce9b89b922c63fcbf` into `.cleanroom-public/`. No unpinned dependency or upstream application input was used.

| Public input | SHA256 of retrieved bytes |
| --- | --- |
| [lcl/checklst.pas](https://gitlab.com/freepascal.org/lazarus/lazarus/-/raw/62c14a4d18c81f222127d42ce9b89b922c63fcbf/lcl/checklst.pas) | `753a73630284eb6c3187381c2c6c01d48083fab9792c2068b1c32f9243f9cb7a` |
| [components/PascalScript/Source/uPSCompiler.pas](https://gitlab.com/freepascal.org/lazarus/lazarus/-/raw/62c14a4d18c81f222127d42ce9b89b922c63fcbf/components/PascalScript/Source/uPSCompiler.pas) | `4f441b778e8fe224933bff9a6838a3eaf28da4e17c39449c6f21220b62525ad7` |
| [components/PascalScript/Source/uPSRuntime.pas](https://gitlab.com/freepascal.org/lazarus/lazarus/-/raw/62c14a4d18c81f222127d42ce9b89b922c63fcbf/components/PascalScript/Source/uPSRuntime.pas) | `886899a670b05d7a79ecf6eb0f87bc2f880ed473fdac86e6628519ce88ab58be` |
| [components/PascalScript/Source/uPSComponent.pas](https://gitlab.com/freepascal.org/lazarus/lazarus/-/raw/62c14a4d18c81f222127d42ce9b89b922c63fcbf/components/PascalScript/Source/uPSComponent.pas) | `0d3e586bd1fd3898380b813d7d3fa7ef56631cbe7b8ca513e2eb8160d8d2e9cf` |
| [components/PascalScript/Source/uPSC_stdctrls.pas](https://gitlab.com/freepascal.org/lazarus/lazarus/-/raw/62c14a4d18c81f222127d42ce9b89b922c63fcbf/components/PascalScript/Source/uPSC_stdctrls.pas) | `5d6de0421f18fb143034cf7786918aac0ab53e6a314fd8e711cec2421ed725ac` |
| [components/PascalScript/Source/uPSR_stdctrls.pas](https://gitlab.com/freepascal.org/lazarus/lazarus/-/raw/62c14a4d18c81f222127d42ce9b89b922c63fcbf/components/PascalScript/Source/uPSR_stdctrls.pas) | `9144d85a180e4a13021ad952c5ed7f89397d99dce996645cdb8777256bbcfa27` |

## Process and validation limits

Python file operations used this worktree's `.venv/bin/python`. The trusted `cartes.runner.SubprocessRunner` from `.cleanroom-tools` was used for external curl and rg commands with argument lists. Python launch was the tool bootstrap; no application source was compiled or executed on the host. No secrets, environment files, keys, Keychain, signing settings or notarization settings were read. No commits, pushes, external messages, signing/notarization operations, publication or releases were performed.

Both frozen fixture SHA256 values match `original.json`. Non-native structural assertions passed for the exact eight compiler property declarations and access rights, eight runtime property bindings, read-only Count, two direct LCL method bindings, eight native exports, distinct adapter Register identity, and implementation SPDX headers. These checks do not establish Pascal compilation, ABI execution, event marshalling, or fixture equivalence for the replacement. Native VM compilation and comparison remain the parent process's responsibility. The recorded arm64 runtime limitation and unrun GUI cases remain as described in the specification; no skipped or unexecuted case is claimed as a pass.

Tests, fixtures, dependency pins, exceptions and gates were not changed. No test observer or test-runner implementation was consulted or modified.

Implementation SHA256: `a68d881850df6e1197a646a2ece593c79ab834d355f4171ad9f952555708f02a`.

Signed: Independent implementer process for T8.4 (third-process clean-room CheckLst implementer)

Date signed: 2026-11-09

## Integration validation (orchestrator)

The attested adapter was integrated byte-exactly, SHA256
a68d881850df6e1197a646a2ece593c79ab834d355f4171ad9f952555708f02a.
A fresh boundary-checked throwaway build VM compiled it against the same pinned
FPC/Lazarus/Cocoa baseline. Two replacement processes produced identical output
and matched both original fixtures exactly:100 compiler/unsupported-runtime
observations and native property/method/event binding snapshots in both handle
states. All native binding assertions passed; script execution remains the
explicit existing arm64 limitation. Manual GUI interaction remains unrun.

Evidence: work/catoastro-execution/T8.4-checklst-replacement-{driver,vm}.log.
Normal macOS builds now require the same exact fixture comparisons. The resolved
old generated-unit entries alone are removed from REUSE/ScanCode exceptions;
no pending exception hash or gate was relaxed. Full application CI, VM build,
automated native launch and complete link-map checks remain required.

## T12.6 metadata-only amendment

Date: 2026-11-09

Prepended only the exact ASCII bytes `{ Modified by catoastro contributors, 2026. }` followed by one LF to `skychart/upsi_checklst.pas`. Every remaining implementation byte is unchanged.

Original implementation SHA256: `a68d881850df6e1197a646a2ece593c79ab834d355f4171ad9f952555708f02a`.

New full implementation SHA256: `b0bf439c43524cf69ab270558ef150f5e7883fc18d86c91bb37c983b55e12dad`.

Exact remaining-body SHA256 (unchanged): `a68d881850df6e1197a646a2ece593c79ab834d355f4171ad9f952555708f02a`.

Python hashlib assertions verified the original SHA256 and that removing this single prefix yields exactly the original bytes and SHA256; the saved files were read back to verify these assertions. Only the implementation and this provenance document were read as task inputs. Python was launched through this worktree's .venv with the trusted cartes.runner from .cleanroom-tools. No compilation, native application execution, tests, commits, pushes or external messages were performed.

Signed: Codex, independent CheckLst implementer process, T12.6 metadata-only amendment

Date signed: 2026-11-09
