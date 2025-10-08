const std = @import("std");
const util = @import("util.zig");

const QueryType = util.QueryType;
const Class = util.Class;

pub const DnsQuestion = struct {
    name: std.ArrayListUnmanaged(u8),
    qtype: QueryType,

    pub fn from_reader(alloc: std.mem.Allocator, reader: *std.Io.Reader) !DnsQuestion {
        const name = try util.read_qname(alloc, reader);
        const qtype = QueryType.from_num(try util.read_u16(reader));
        const class = Class.from_num(try util.read_u16(reader));

        std.debug.print("query name: {s}\n", .{name.items});
        std.debug.print("query type: {any}\n", .{qtype});
        std.debug.print("query class: {any}\n", .{class});

        return DnsQuestion{ .name = name, .qtype = qtype };
    }
};
