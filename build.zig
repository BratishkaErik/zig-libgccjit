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

    const examples_names = .{
        "gcc_tutorial_1",
        "gcc_tutorial_2",
        "gcc_tutorial_3",
        "gcc_tutorial_4",
        "gcc_tutorial_5",
    };
    inline for (examples_names) |example_name| {
        const example = b.addExecutable(.{
            .name = example_name,
            .root_source_file = .{ .path = "examples/" ++ example_name ++ ".zig" },
            .target = target,
            .optimize = optimize,
        });

        example.addAnonymousModule(
            "zig-libgccjit",
            .{ .source_file = .{ .path = "src/main.zig" } },
        );

        example.linkLibC();
        example.addLibraryPath("/usr/lib/gcc/x86_64-pc-linux-gnu/12/");
        example.linkSystemLibrary("gccjit");

        example.install();

        const example_run_cmd = example.run();
        example_run_cmd.step.dependOn(b.getInstallStep());
        if (b.args) |args| {
            example_run_cmd.addArgs(args);
        }

        const example_tests = b.addTest(.{
            .root_source_file = .{ .path = "examples/" ++ example_name ++ ".zig" },
            .target = target,
            .optimize = optimize,
        });

        example_tests.addAnonymousModule(
            "zig-libgccjit",
            .{ .source_file = .{ .path = "src/main.zig" } },
        );

        example_tests.linkLibC();
        example_tests.addLibraryPath("/usr/lib/gcc/x86_64-pc-linux-gnu/12/");
        example_tests.linkSystemLibrary("gccjit");

        const example_run_step = b.step("run_" ++ example_name, "Compile and run " ++ example_name);
        example_run_step.dependOn(&example_run_cmd.step);

        const example_test_step = b.step("test_" ++ example_name, "Test " ++ example_name);
        example_test_step.dependOn(&example_tests.run().step);
    }
}
