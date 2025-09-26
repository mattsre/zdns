const std = @import("std");

const expectEqual = std.testing.expectEqual;
const expectError = std.testing.expectError;

pub const QueryResponse = enum {
    query,
    response,

    pub fn from_bool(is_response: bool) !QueryResponse {
        if (is_response) {
            return .response;
        }

        return .query;
    }
};

pub const OpCode = enum {
    standard,
    inverse,
    serverStatus,
    reserved,

    pub fn from_num(num: u8) !OpCode {
        return switch (num) {
            0 => .standard,
            1 => .inverse,
            2 => .serverStatus,
            3 => .reserved,
            else => error.UnknownOpCode,
        };
    }
};

pub const ResponseCode = enum {
    noError,
    formatError,
    serverFailure,
    nxDomain,
    notImplemented,
    refused,
    reserved,

    pub fn from_num(num: u8) !ResponseCode {
        return switch (num) {
            0 => .noError,
            1 => .formatError,
            2 => .serverFailure,
            3 => .nxDomain,
            4 => .notImplemented,
            5 => .refused,
            6 => .reserved,
            else => error.UnknownResponseCode,
        };
    }
};

pub const Packet = struct {
    header: Header,
    questions: [1]Question,
    answers: [1]ARecord,
    authorities: [1]ARecord,
    additional: [1]ARecord,
};

pub const Header = struct {
    id: u16,
    qr: QueryResponse,
    opcode: OpCode,
    authoritative: bool,
    truncated: bool,
    recursionDesired: bool,
    recursionAvailable: bool,
    z: bool,
    authedData: bool,
    checkingDisabled: bool,
    rcode: ResponseCode,
    questionCount: u16,
    answerCount: u16,
    authorityCount: u16,
    additionalCount: u16,

    pub fn from_reader(reader: *std.Io.Reader) !Header {
        var header: Header = undefined;
        header.id = try read_u16(reader);

        var flags = try reader.takeByte();
        header.qr = try QueryResponse.from_bool((flags & @as(u8, 1 << 7)) > 0);
        header.opcode = try OpCode.from_num((flags >> 3) & 0x0F);
        header.authoritative = (flags & @as(u8, 1 << 2)) > 0;
        header.truncated = (flags & @as(u8, 1 << 1)) > 0;
        header.recursionDesired = (flags & @as(u8, 1 << 0)) > 0;

        flags = try reader.takeByte();
        header.recursionAvailable = (flags & @as(u8, 1 << 7)) > 0;
        header.z = (flags & @as(u8, 1 << 6)) > 0;
        header.authedData = (flags & @as(u8, 1 << 5)) > 0;
        header.checkingDisabled = (flags & @as(u8, 1 << 4)) > 0;
        header.rcode = try ResponseCode.from_num(flags & 0x0F);

        header.questionCount = try read_u16(reader);
        header.answerCount = try read_u16(reader);
        header.authorityCount = try read_u16(reader);
        header.additionalCount = try read_u16(reader);

        return header;
    }
};

pub const LabelSequence = struct {};

pub const Question = struct {
    name: LabelSequence,
    recordType: u16,
    class: u16,
};

pub const RecordPreamble = struct {
    name: LabelSequence,
    recordType: u16,
    class: u16,
    ttl: u32,
    length: u16,
};

pub const ARecord = struct {
    preamble: RecordPreamble,
    ip: u32,
};

fn read_u16(reader: *std.Io.Reader) !u16 {
    const first = try reader.takeByte();
    const second = try reader.takeByte();
    return (@as(u16, first) << 8) | @as(u16, second);
}

test "valid query response" {
    try expectEqual(QueryResponse.query, QueryResponse.from_bool(false));
    try expectEqual(QueryResponse.response, QueryResponse.from_bool(true));
}

test "valid opcodes" {
    try expectEqual(OpCode.standard, OpCode.from_num(0));
    try expectEqual(OpCode.inverse, OpCode.from_num(1));
    try expectEqual(OpCode.serverStatus, OpCode.from_num(2));
    try expectEqual(OpCode.reserved, OpCode.from_num(3));
}

test "handle invalid opcode" {
    try expectError(error.UnknownOpCode, OpCode.from_num(255));
}

test "valid response codes" {
    try expectEqual(ResponseCode.noError, ResponseCode.from_num(0));
    try expectEqual(ResponseCode.formatError, ResponseCode.from_num(1));
    try expectEqual(ResponseCode.serverFailure, ResponseCode.from_num(2));
    try expectEqual(ResponseCode.nxDomain, ResponseCode.from_num(3));
    try expectEqual(ResponseCode.notImplemented, ResponseCode.from_num(4));
    try expectEqual(ResponseCode.refused, ResponseCode.from_num(5));
    try expectEqual(ResponseCode.reserved, ResponseCode.from_num(6));
}

test "handle invalid response code" {
    try expectError(error.UnknownResponseCode, ResponseCode.from_num(255));
}
