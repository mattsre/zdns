const std = @import("std");
const proto = @import("proto.zig");

pub fn main() !void {
    const file = try std.fs.cwd().openFile("data/response_packet.txt", .{});

    var packet_buffer: [512]u8 = undefined;
    var file_reader = file.reader(&packet_buffer);
    const reader = &file_reader.interface;

    const header = try proto.Header.from_reader(reader);
    std.debug.print("got dns header: {any}\n", .{header});

    defer file.close();
}

test {
    _ = proto;
}
