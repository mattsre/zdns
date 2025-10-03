const std = @import("std");
const util = @import("util.zig");

const expectEqual = std.testing.expectEqual;
const expectError = std.testing.expectError;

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
        header.id = try util.read_u16(reader);

        var flags = try reader.takeByte();
        header.qr = try QueryResponse.from_byte(flags);
        header.opcode = try OpCode.from_byte(flags);
        header.authoritative = isAuthoritative(flags);
        header.truncated = isTruncated(flags);
        header.recursionDesired = useRecursion(flags);

        flags = try reader.takeByte();
        header.recursionAvailable = recursionAvailable(flags);
        header.z = zSet(flags);
        header.authedData = containsAuthData(flags);
        header.checkingDisabled = checkingDisabled(flags);
        header.rcode = try ResponseCode.from_byte(flags);

        header.questionCount = try util.read_u16(reader);
        header.answerCount = try util.read_u16(reader);
        header.authorityCount = try util.read_u16(reader);
        header.additionalCount = try util.read_u16(reader);

        return header;
    }
};

pub const QueryResponse = enum {
    query,
    response,

    fn from_byte(byte: u8) !QueryResponse {
        if (byte & @as(u8, 1 << 7) > 0) {
            return .response;
        }

        return .query;
    }
};

test "queryresponse from_byte" {
    const query = 0b00000000;
    try expectEqual(QueryResponse.query, QueryResponse.from_byte(query));
    const response = 0b10000000;
    try expectEqual(QueryResponse.response, QueryResponse.from_byte(response));
}

pub const OpCode = enum {
    standard,
    inverse,
    serverStatus,
    reserved,

    fn from_byte(byte: u8) !OpCode {
        return switch ((byte >> 3) & 0x0F) {
            0 => .standard,
            1 => .inverse,
            2 => .serverStatus,
            3 => .reserved,
            else => error.UnknownOpCode,
        };
    }
};

test "opcode from_byte" {
    const standard = 0b00000000;
    try expectEqual(OpCode.standard, OpCode.from_byte(standard));
    const inverse = 0b00001000;
    try expectEqual(OpCode.inverse, OpCode.from_byte(inverse));
    const serverStatus = 0b00010000;
    try expectEqual(OpCode.serverStatus, OpCode.from_byte(serverStatus));
    const reserved = 0b00011000;
    try expectEqual(OpCode.reserved, OpCode.from_byte(reserved));
    const unknown = 0b01111000;
    try expectError(error.UnknownOpCode, OpCode.from_byte(unknown));
}

fn isAuthoritative(byte: u8) bool {
    return byte & @as(u8, 1 << 2) > 0;
}

test "isAuthoritative" {
    const authByte = 0b00000100;
    try expectEqual(true, isAuthoritative(authByte));
    const nonAuthoritativeByte = 0b00000000;
    try expectEqual(false, isAuthoritative(nonAuthoritativeByte));
}

fn isTruncated(byte: u8) bool {
    return byte & @as(u8, 1 << 1) > 0;
}

test "isTruncated" {
    const truncatedByte = 0b00000010;
    try expectEqual(true, isTruncated(truncatedByte));
    const nonTruncatedByte = 0b00000000;
    try expectEqual(false, isTruncated(nonTruncatedByte));
}

fn useRecursion(byte: u8) bool {
    return byte & @as(u8, 1 << 0) > 0;
}

test "useRecursion" {
    const recursiveByte = 0b00000001;
    try expectEqual(true, useRecursion(recursiveByte));
    const nonRecursiveByte = 0b00000000;
    try expectEqual(false, useRecursion(nonRecursiveByte));
}

fn recursionAvailable(byte: u8) bool {
    return byte & @as(u8, 1 << 7) > 0;
}

test "recursionAvailable" {
    const recursiveByte = 0b10000000;
    try expectEqual(true, recursionAvailable(recursiveByte));
    const nonRecursiveByte = 0b00000000;
    try expectEqual(false, recursionAvailable(nonRecursiveByte));
}

fn zSet(byte: u8) bool {
    return byte & @as(u8, 1 << 6) > 0;
}

test "zSet" {
    const zByte = 0b01000000;
    try expectEqual(true, zSet(zByte));
    const nonZByte = 0b0000000;
    try expectEqual(false, zSet(nonZByte));
}

fn containsAuthData(byte: u8) bool {
    return byte & @as(u8, 1 << 5) > 0;
}

test "containsAuthData" {
    const authDataByte = 0b00100000;
    try expectEqual(true, containsAuthData(authDataByte));
    const nonAuthDataByte = 0b00000000;
    try expectEqual(false, containsAuthData(nonAuthDataByte));
}

fn checkingDisabled(byte: u8) bool {
    return byte & @as(u8, 1 << 4) > 0;
}

test "checkingDisabled" {
    const checkingDisabledByte = 0b00010000;
    try expectEqual(true, checkingDisabled(checkingDisabledByte));
    const checkingEnabledByte = 0b00000000;
    try expectEqual(false, checkingDisabled(checkingEnabledByte));
}

pub const ResponseCode = enum {
    noError,
    formatError,
    serverFailure,
    nxDomain,
    notImplemented,
    refused,
    reserved,

    fn from_byte(byte: u8) !ResponseCode {
        return switch (byte & 0x0F) {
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

test "responsecode from_byte" {
    const noError = 0b00000000;
    try expectEqual(ResponseCode.noError, ResponseCode.from_byte(noError));
    const formatError = 0b00000001;
    try expectEqual(ResponseCode.formatError, ResponseCode.from_byte(formatError));
    const serverFailure = 0b00000010;
    try expectEqual(ResponseCode.serverFailure, ResponseCode.from_byte(serverFailure));
    const nxDomain = 0b00000011;
    try expectEqual(ResponseCode.nxDomain, ResponseCode.from_byte(nxDomain));
    const notImplemented = 0b00000100;
    try expectEqual(ResponseCode.notImplemented, ResponseCode.from_byte(notImplemented));
    const refused = 0b00000101;
    try expectEqual(ResponseCode.refused, ResponseCode.from_byte(refused));
    const reserved = 0b00000110;
    try expectEqual(ResponseCode.reserved, ResponseCode.from_byte(reserved));
    const unknown = 0b00001111;
    try expectError(error.UnknownResponseCode, ResponseCode.from_byte(unknown));
}
