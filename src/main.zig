const std = @import("std");
const proto = @import("proto/lib.zig");

pub fn main() !void {
    const file = try std.fs.cwd().openFile("data/response_packet.txt", .{});

    var packet_buffer: [512]u8 = undefined;
    var file_reader = file.reader(&packet_buffer);
    const reader = &file_reader.interface;

    var alloc_buffer: [512]u8 = undefined;
    var fixed_allocator = std.heap.FixedBufferAllocator.init(&alloc_buffer);
    const alloc = fixed_allocator.allocator();

    const packet = try proto.Packet.from_reader(alloc, reader);
    std.debug.print("got dns headers: {any}\n", .{packet.header});

    for (packet.questions.items) |ques| {
        std.debug.print("got question domain: {s}\n", .{ques.name.items});
        std.debug.print("got question type: {any}\n", .{ques.qtype});
    }

    for (packet.answers.items) |ans| {
        std.debug.print("got domain: {s}\n", .{ans.domain.items});
        std.debug.print("got addr: {any}\n", .{ans.addr});
        std.debug.print("got ttl: {d}\n", .{ans.ttl});
    }
    defer file.close();
}

test {
    _ = proto;
}
