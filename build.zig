const std = @import("std");

// Although this function looks imperative, note that its job is to
// declaratively construct a build graph that will be executed by an external
// runner.
pub fn build(b: *std.Build) void {
    // Standard target options allows the person running `zig build` to choose
    // what target to build for. Here we do not override the defaults, which
    // means any target is allowed, and the default is native. Other options
    // for restricting supported target set are available.
    const target = b.standardTargetOptions(.{});

    // Standard optimization options allow the person running `zig build` to select
    // between Debug, ReleaseSafe, ReleaseFast, and ReleaseSmall. Here we do not
    // set a preferred release mode, allowing the user to decide how to optimize.
    const optimize = b.standardOptimizeOption(.{});

    // Creates a step for unit testing.
    const exe_tests = b.addTest(.{
        .root_source_file = .{ .path = "src/main.zig" },
        .target = target,
        .optimize = optimize,
    });

    exe_tests.linkLibC();
    exe_tests.addLibraryPath("/usr/lib/gcc/x86_64-pc-linux-gnu/12/");
    exe_tests.linkSystemLibrary("gccjit");

    // Similar to creating the run step earlier, this exposes a `test` step to
    // the `zig build --help` menu, providing a way for the user to request
    // running the unit tests.
    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&exe_tests.run().step);

    const tutorial_1 = b.addExecutable(.{
        .name = "tutorial_1",
        .root_source_file = .{ .path = "examples/tutorial_1.zig" },
        .target = target,
        .optimize = optimize,
    });

    tutorial_1.addAnonymousModule("zig-gccjit", .{ .source_file = .{ .path = "src/main.zig" } });
    tutorial_1.linkLibC();
    tutorial_1.addLibraryPath("/usr/lib/gcc/x86_64-pc-linux-gnu/12/");
    tutorial_1.linkSystemLibrary("gccjit");

    tutorial_1.install();

    const tutorial_1_run_cmd = tutorial_1.run();
    tutorial_1_run_cmd.step.dependOn(b.getInstallStep());

    const tutorial_1_run_step = b.step("run-tutorial-1", "Compile and run Tutorial 1");
    tutorial_1_run_step.dependOn(&tutorial_1_run_cmd.step);
}
