# Contributing

Contributions are welcome to the current Phoenix ROM implementation, tests
and compatibility documentation.

Before submitting a change:

1. Rebuild the ROM and assemble the affected guest tests.
2. Add an independent expected-result test for the changed behavior where
   practical, including stack/register preservation and error paths.
3. Execute relevant Sweet16 tests when they are affected. State platform,
   memory size, emulator revision and what was actually observed.
4. Update the current compatibility limits and generated API inventory when
   public behavior changes.

`make check` intentionally compares against the published current ROM. During
firmware development, a mismatch is expected until the next release's reference
image, metadata and documentation are updated together. Do not replace the
reference merely to hide a regression.

Use your own code and material that can legally be contributed. Do not submit
Apple ROM code, proprietary system/game images, copied Apple fonts, recordings,
private data or traces containing original ROM instructions. Describe required
interfaces and observable input/output behavior instead.

For a compatibility report, include the Phoenix version/checksum, emulator
revision, RAM size, system/application versions, exact reproduction steps and
whether the UI still processes subsequent input. Identify a missing Toolbox
selector or ROM entry point when available. Supply metadata and instructions
for locally held media rather than attaching proprietary disk images.

By intentionally submitting a contribution, you agree to license your original
contribution under this project's MIT License. Retain any applicable third-party
notices and identify third-party material explicitly.
