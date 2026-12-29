# Contributing

Issues and pull requests are welcome. Keep changes focused, preserve Delphi and
Free Pascal compatibility, and include regression coverage for behavior changes.

Follow the [setup guide](README.md#quick-start) and initialize the binding submodule after cloning.

```sh
git submodule update --init --recursive
```

Binding changes belong in `nalilord/SDL3-for-Pascal`; update the `Lib/SDL3`
submodule pointer here only after that binding revision is available upstream.

## Before opening a pull request

Run the source checks from the repository root.

```sh
node Tools/check-pascal-style.js
bash Tests/test-unit-dependencies.sh
bash Tests/test-build-targets.sh
```

Run the native suites for the available toolchains. The Win64 runner copies
`SDL3.dll` and `SDL3_ttf.dll` from `Bin/Win64/` into the test output.

```sh
bash Tests/run-tests.sh Win64
bash Tests/run-tests.sh Linux64
bash Tests/run-tests.sh Linux64 delphi
```

Use an unused `OUTPUT_ROOT` when retaining fresh build evidence. The XML loader
is available on Delphi only. See the [Delphi Linux setup](Docs/DEVELOPER_GUIDE.md#delphi-linux-x86-64)
for the SDK and generated form fixtures. Run `bash Tests/compile-platforms.sh` on
a Windows machine with WSL and the additional Delphi targets installed.

## Documenting a control

- Register new public visual classes in the [API test](Tests/AllPublicApiTests.dpr) and [Test Lab](Examples/01_test_lab/TestLab.App.pas).
- Link the class, its implementation and its example in the [control index](Docs/CONTROLS.md). Describe ownership, input and defaults in the [developer guide](Docs/DEVELOPER_GUIDE.md).
- The [Form Designer](Tools/FormDesigner/README.md) offers new controls and properties of the XML loader. Add an entry and an icon for new elements, then run `FormDesigner -self-test`.
- Update the [unit map](Docs/ARCHITECTURE.md#unit-ownership) for new units. Keep the [Test Lab section map](Examples/01_test_lab/README.md#section-map) in capture order.
- Use [Test Lab capture mode](Examples/01_test_lab/README.md#unattended-runs) for visual changes. Keep raw BMPs under `Bin/`. For the [gallery](Docs/GALLERY.md), export representative PNGs to `Docs/images/` at native resolution and include descriptive alt text.

## Code and architecture

- Follow the [code style guide](Docs/CODE_STYLE.md). The automated checker covers
  the mechanical rules.
- Put concrete controls in their responsibility-based `Controls.*` owner.
- Foundation units must not depend on concrete control categories or aggregate
  facades. Categories must not import aggregate facades.
- Preserve ownership, callback ordering, and callback-lifetime guards.
- Add visual evidence in Dark, Reactor, and Studio for rendering changes.

See the [architecture guide](Docs/ARCHITECTURE.md) for the owner map, dependency
rules, subclass hooks, and public migration guidance.
