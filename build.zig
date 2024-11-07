const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const wrapper_mod = b.addModule("zig-libgccjit", .{
        .root_source_file = b.path("src/wrapper.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    wrapper_mod.addLibraryPath(.{ .cwd_relative = "/usr/lib/gcc/x86_64-pc-linux-gnu/13/" });
    wrapper_mod.linkSystemLibrary("gccjit", .{});

    const main_tests = b.addTest(.{
        .root_source_file = wrapper_mod.root_source_file.?,
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    main_tests.root_module.addLibraryPath(.{ .cwd_relative = "/usr/lib/gcc/x86_64-pc-linux-gnu/13/" });
    main_tests.root_module.linkSystemLibrary("gccjit", .{});

    const run_main_tests = b.addRunArtifact(main_tests);

    const test_step = b.step("test", "Run library tests");
    test_step.dependOn(&run_main_tests.step);
}
