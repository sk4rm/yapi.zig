const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{
        .default_target = .{ .os_tag = .windows },
    });
    const optimize = b.standardOptimizeOption(.{});

    const main = b.createModule(.{
        .target = target,
        .optimize = optimize,
        .root_source_file = b.path("src/main.zig"),
    });

    const root = b.createModule(.{
        .target = target,
        .optimize = optimize,
        .root_source_file = b.path("src/root.zig"),
    });

    const exe_main = b.addExecutable(.{
        .name = "main",
        .root_module = main,
    });

    const dll_root = b.addLibrary(.{
        .linkage = .dynamic,
        .name = "foo",
        .root_module = root,
    });

    b.installArtifact(exe_main);
    b.installArtifact(dll_root);

    const step_check = b.step("check", "Check if project compiles");
    step_check.dependOn(&exe_main.step);
    step_check.dependOn(&dll_root.step);

    const run_main = b.addRunArtifact(exe_main);
    run_main.step.dependOn(b.getInstallStep());

    const step_run = b.step("run", "Run main.exe");
    step_run.dependOn(&run_main.step);
}
