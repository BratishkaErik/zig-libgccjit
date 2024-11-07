// SPDX-FileCopyrightText: 2023 Eric Joldasov
//
// SPDX-License-Identifier: CC0-1.0

const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const abi_version = b.option(u32, "abi_version", "Choose ABI version for libgccjit (default: 0)") orelse 0;

    const options = b.addOptions();
    options.addOption(u32, "abi_version", abi_version);
    const options_mod = options.createModule();

    const mod_raw_bindings = b.addModule("raw_bindings", .{
        .root_source_file = b.path("src/bindings.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
        .imports = &.{
            .{
                .name = "options",
                .module = options_mod,
            },
        },
    });
    mod_raw_bindings.addLibraryPath(.{ .cwd_relative = "/usr/lib/gcc/x86_64-pc-linux-gnu/13/" });
    mod_raw_bindings.linkSystemLibrary("gccjit", .{});

    const mod_wrapper = b.addModule("wrapper", .{
        .root_source_file = b.path("src/wrapper.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{
                .name = "options",
                .module = options_mod,
            },
            .{
                .name = "raw_bindings",
                .module = mod_raw_bindings,
            },
        },
    });

    const main_tests = b.addTest(.{
        .root_source_file = mod_wrapper.root_source_file.?,
        .target = target,
        .optimize = optimize,
    });
    main_tests.root_module.addImport("options", options_mod);
    main_tests.root_module.addImport("raw_bindings", mod_raw_bindings);

    const run_main_tests = b.addRunArtifact(main_tests);

    const test_step = b.step("test", "Run library tests");
    test_step.dependOn(&run_main_tests.step);
}
