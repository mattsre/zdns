const std = @import("std");
const util = @import("util.zig");

const expect = std.testing.expect;

const QueryType = util.QueryType;
const Class = util.Class;

pub const ARecord = struct {
    domain: std.ArrayListUnmanaged(u8),
    addr: []u8,
    ttl: u32,
};

pub const UnknownRecord = struct {
    domain: std.ArrayListUnmanaged(u8),
    qtype: QueryType,
    dataLen: u16,
    ttl: u32,
};

pub fn read_record(alloc: std.mem.Allocator, reader: *std.Io.Reader) !ARecord {
    const qname = try util.read_qname(alloc, reader);
    const qtype = QueryType.from_num(try util.read_u16(reader));
    const class = Class.from_num(try util.read_u16(reader));
    const ttl = try util.read_u32(reader);
    const data_len = try util.read_u16(reader);

    std.debug.print("record name: {s}\n", .{qname.items});
    std.debug.print("record type: {any}\n", .{qtype});
    std.debug.print("record class: {any}\n", .{class});
    std.debug.print("record ttl: {d}\n", .{ttl});
    std.debug.print("record data len: {d}\n", .{data_len});

    const ip = try reader.take(4);
    for (ip) |part| {
        std.debug.print("ip part: {d}\n", .{part});
    }

    return ARecord{
        .domain = qname,
        .addr = ip,
        .ttl = ttl,
    };
}
