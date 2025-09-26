const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const exe = b.addExecutable(.{ .name = "zdns", .root_module = b.createModule(.{ .root_source_file = b.path("src/main.zig"), .target = target, .optimize = optimize }) });

    b.installArtifact(exe);

    const run_main = b.addRunArtifact(exe);
    const run_step = b.step("run", "run the application");
    run_step.dependOn(&run_main.step);

    const unit_tests_exe = b.addTest(.{
        .root_module = b.createModule(.{ .root_source_file = b.path("src/main.zig"), .target = target, .optimize = optimize }),
    });

    const run_tests = b.addRunArtifact(unit_tests_exe);
    const test_step = b.step("test", "run unit tests");
    test_step.dependOn(&run_tests.step);
}
