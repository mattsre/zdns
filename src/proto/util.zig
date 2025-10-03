const std = @import("std");

const expect = std.testing.expect;
const expectEqual = std.testing.expectEqual;
const expectError = std.testing.expectError;

pub const Class = enum {
    in,
    cs,
    ch,
    hs,
    unknown,

    pub fn from_num(num: u16) Class {
        return switch (num) {
            1 => .in,
            2 => .cs,
            3 => .ch,
            4 => .hs,
            else => .unknown,
        };
    }
};

pub const QueryType = enum {
    a,
    unknown,

    pub fn from_num(num: u16) QueryType {
        return switch (num) {
            1 => .a,
            else => .unknown,
        };
    }
};

pub fn read_u16(reader: *std.Io.Reader) !u16 {
    const first = try reader.takeByte();
    const second = try reader.takeByte();
    return (@as(u16, first) << 8) | @as(u16, second);
}

test "read_u16" {
    var readerBuf: [2]u8 = undefined;
    const twoByteStream = [_]u8{ 0b00000001, 0b00001000 };
    var bufReader = std.testing.Reader.init(&readerBuf, &.{
        .{ .buffer = &twoByteStream },
    });
    const reader = &bufReader.interface;

    try expectEqual(264, read_u16(reader));
}

test "empty stream read_u16" {
    var readerBuf: [2]u8 = undefined;
    const emptyStream = [_]u8{};
    var bufReader = std.testing.Reader.init(&readerBuf, &.{
        .{ .buffer = &emptyStream },
    });
    const reader = &bufReader.interface;

    try expectError(error.EndOfStream, read_u16(reader));
}

pub fn read_u32(reader: *std.Io.Reader) !u32 {
    const first = try reader.takeByte();
    const second = try reader.takeByte();
    const third = try reader.takeByte();
    const fourth = try reader.takeByte();
    return (@as(u32, first) << 24) | (@as(u32, second) << 16) | (@as(u32, third) << 8) | (@as(u32, fourth) << 0);
}

test "read_u32" {
    var readerBuf: [4]u8 = undefined;
    const fourByteStream = [_]u8{ 0b00000000, 0b00000001, 0b00000001, 0b11010000 };
    var bufReader = std.testing.Reader.init(&readerBuf, &.{
        .{ .buffer = &fourByteStream },
    });
    const reader = &bufReader.interface;

    try expectEqual(66_000, read_u32(reader));
}

test "empty stream read_u32" {
    var readerBuf: [4]u8 = undefined;
    const emptyStream = [_]u8{};
    var bufReader = std.testing.Reader.init(&readerBuf, &.{
        .{ .buffer = &emptyStream },
    });
    const reader = &bufReader.interface;

    try expectError(error.EndOfStream, read_u32(reader));
}

pub fn read_qname(alloc: std.mem.Allocator, reader: *std.Io.Reader) !std.ArrayListUnmanaged(u8) {
    const maxJumps: u8 = 5;
    var currentJumps: u8 = 0;
    var jumped = false;

    var firstDelimAppended = false;
    var output = try std.ArrayListUnmanaged(u8).initCapacity(alloc, 1);

    while (true) {
        if (currentJumps >= maxJumps) {
            return error.TooManyJumps;
        }

        const lenByte = try reader.peekByte();

        // if the length byte starts with 11, its a pointer
        // eg. 0b11001100 is a pointer byte to an offset of 12
        if ((lenByte & 0xC0) == 0xC0) {
            if (!jumped) {
                reader.seek += 2;
            }

            const offsetByte = try reader.peekByte();
            const offset = ((@as(u16, lenByte) ^ 0xC0) << 8) | offsetByte;
            reader.seek = offset;

            jumped = true;
            currentJumps += 1;

            continue;
        } else {
            reader.seek += 1;

            // domain names are terminated by an empty length byte
            if (lenByte == 0) {
                break;
            }

            if (firstDelimAppended) {
                // add "." delimiter betwen domains
                try output.append(alloc, 0x2E);
            } else {
                firstDelimAppended = true;
            }

            const label = try reader.peek(lenByte);
            std.debug.print("label: {s}\n", .{label});
            try output.appendSlice(alloc, label);

            reader.seek += lenByte;
        }
    }

    return output;
}

test "read_qname no jumps" {
    var readerBuf: [128]u8 = undefined;
    // google.com in binary with trailing empty length byte
    const domainByteStream = [_]u8{
        0b00000110,
        0b01100111,
        0b01101111,
        0b01101111,
        0b01100111,
        0b01101100,
        0b01100101,
        0b00000011,
        0b01100011,
        0b01101111,
        0b01101101,
        0b00000000,
    };
    var bufReader = std.testing.Reader.init(&readerBuf, &.{
        .{ .buffer = &domainByteStream },
    });
    const reader = &bufReader.interface;

    var allocBuf: [512]u8 = undefined;
    var fixed_allocator = std.heap.FixedBufferAllocator.init(&allocBuf);
    const alloc = fixed_allocator.allocator();

    var expected = try std.ArrayListUnmanaged(u8).initCapacity(alloc, 1);
    try expected.appendSlice(alloc, "google.com");

    const qname = try read_qname(alloc, reader);
    try expect(std.mem.eql(u8, expected.items, qname.items));
}

test "read_qname rfc1035 example with jumps" {
    var readerBuf: [128]u8 = undefined;
    // f.isi.arpa in binary with trailing empty length byte
    const domainByteStream = [_]u8{
        0b00000001,
        0b01100110,
        0b00000011,
        0b01101001,
        0b01110011,
        0b01101001,
        0b00000100,
        0b01100001,
        0b01110010,
        0b01110000,
        0b01100001,
        0b00000000,
    };
    var bufReader = std.testing.Reader.init(&readerBuf, &.{
        .{ .buffer = &domainByteStream },
    });
    const reader = &bufReader.interface;

    var allocBuf: [512]u8 = undefined;
    var fixed_allocator = std.heap.FixedBufferAllocator.init(&allocBuf);
    const alloc = fixed_allocator.allocator();

    var expected = try std.ArrayListUnmanaged(u8).initCapacity(alloc, 1);
    try expected.appendSlice(alloc, "google.com");

    const qname = try read_qname(alloc, reader);
    try expect(std.mem.eql(u8, expected.items, qname.items));
}
