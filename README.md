<!--
SPDX-FileCopyrightText: 2023 Eric Joldasov

SPDX-License-Identifier: CC0-1.0
-->
<!--
style: Google Developer Documentation Style Guide
reason: Toolchain integration library for systems programmers — dense technical reference, parameter tables, zero narrative overhead.
doc-type: reference
audience: Systems programmers integrating JIT compilation or AOT code generation into Zig projects.
-->

# zig-libgccjit — wrapper and bindings for libgccjit.h

## Description

[wrapper] and [raw-bindings] for the libgccjit C API (`libgccjit.h`), covering
ABI versions 0–28. Tested with Zig 0.15.0.

## Prerequisites

Install `libgccjit` (dev headers and shared library) from your system package
manager or [GCC upstream].

> [!NOTE]
> libgccjit is often installed to a non-standard path. Use `--search-prefix`
> or `addLibraryPath` in `build.zig` to point the linker to the correct
> directory.

## Quick Start

Add the dependency to `build.zig.zon`:

```sh
zig fetch --save 'git+https://git.sr.ht/~bratishkaerik/zig-libgccjit#main'
```

Import and expose the module in `build.zig`:

```zig
const dep_zig_libgccjit = b.dependency("zig_libgccjit", .{
    .target = target,
    .optimize = optimize,
});
const mod_gccjit = dep_zig_libgccjit.module("wrapper");
main_mod.addImport("gccjit", mod_gccjit);
```

In your program:

```zig
const gccjit = @import("gccjit");
const ctx = try gccjit.Context.acquire();
defer ctx.release();
// … compose and compile
```

## Module Reference

### `wrapper` — idiomatic Zig API

Every `gcc_jit_*` opaque pointer becomes a Zig type with method receivers, error
unions instead of nullable returns, and comptime enums for options. Import via
any name you choose, then call directly:

```zig
const gccjit = @import("gccjit");

const ctx = try gccjit.Context.acquire();
defer ctx.release();

const result = try ctx.compile();
const code = try result.getCode(gccjit.OutputKind.compiledObject);
```

Key types: `Context`, `Result`, `Object`, `Location`, `Type`, `Field`, `Struct`,
`Function`, `Block`, `RValue`, `LValue`, `Param`, `Case`, `Timer`, `ExtAsm`.
Each carries `toC()` / `fromC()` for direct interop with the raw ABI when
needed.

### `raw_bindings` — direct C ABI

One-to-one `extern fn` declarations for every function in `libgccjit.h`. Each
returns nullable pointers — use `orelse` to handle failures.

```zig
const c = @import("gccjit_raw");

const ctx = c.gcc_jit_context_acquire() orelse return error.NullContext;
defer c.gcc_jit_context_release(ctx);
```

> [!TIP]
> Prefer `wrapper` unless you need fine-grained ABI control or are porting
> existing C code line-by-line.

## Configuration

### `abi_version`

Selects `LIBGCCJIT_ABI_VERSION`. Higher values expose more API surface; lower
values maximize compatibility with older libgccjit installations. Using a
function gated behind an unselected version produces a compile-time error.

- **Type:** `u32` — **Default:** `0` — **Range:** 0–28

```zig
const dep = b.dependency("zig_libgccjit", .{
    .target = target,
    .optimize = optimize,
    .abi_version = @as(u32, 24),
});
```

## Examples

- [official_tutorial_part_1] — Hello World (`greet`)
- [official_tutorial_part_2] — Trivial function (`sq`)
- [official_tutorial_part_3] — Loops and variables
- [official_tutorial_part_4] — JIT-compiled toy VM
- [official_tutorial_part_5] — AOT brainf compiler for the "brainf" language

Each example is a standalone Zig package with its own `build.zig` and
`build.zig.zon`. Source inputs reside in each part's `compiler_input/`
subdirectory.

## License

Licensed under the [REUSE standard]. See [LICENSES/] and copyright notices in
individual files. Source code (`src/`) is GPL-3.0-or-later; build and config
files are CC0-1.0.

[GCC upstream]:         https://gcc.gnu.org/
[LICENSES/]:            LICENSES/
[official_tutorial_part_1]: examples/official_tutorial_part_1/
[official_tutorial_part_2]: examples/official_tutorial_part_2/
[official_tutorial_part_3]: examples/official_tutorial_part_3/
[official_tutorial_part_4]: examples/official_tutorial_part_4/
[official_tutorial_part_5]: examples/official_tutorial_part_5/
[raw-bindings]:         src/bindings.zig
[REUSE standard]:       https://reuse.software/
[src/bindings.zig]:     src/bindings.zig
[src/wrapper.zig]:      src/wrapper.zig
[wrapper]:              src/wrapper.zig
