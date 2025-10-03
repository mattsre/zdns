const std = @import("std");
const header = @import("header.zig");
const question = @import("question.zig");
const record = @import("record.zig");
const util = @import("util.zig");

pub const Packet = struct {
    header: header.Header,
    questions: std.ArrayListUnmanaged(question.DnsQuestion),
    answers: std.ArrayListUnmanaged(record.ARecord),
    authorities: std.ArrayListUnmanaged(record.ARecord),
    additional: std.ArrayListUnmanaged(record.ARecord),

    pub fn from_reader(alloc: std.mem.Allocator, reader: *std.Io.Reader) !Packet {
        const h = try header.Header.from_reader(reader);

        var questions = try std.ArrayListUnmanaged(question.DnsQuestion).initCapacity(alloc, h.questionCount);
        for (0..h.questionCount) |_| {
            const q = try question.DnsQuestion.from_reader(alloc, reader);
            try questions.append(alloc, q);
        }

        var answers = try std.ArrayListUnmanaged(record.ARecord).initCapacity(alloc, h.answerCount);
        for (0..h.answerCount) |_| {
            const a = try record.read_record(alloc, reader);
            try answers.append(alloc, a);
        }

        var authorities = try std.ArrayListUnmanaged(record.ARecord).initCapacity(alloc, h.authorityCount);
        for (0..h.authorityCount) |_| {
            const a = try record.read_record(alloc, reader);
            try authorities.append(alloc, a);
        }
        var additional = try std.ArrayListUnmanaged(record.ARecord).initCapacity(alloc, h.additionalCount);
        for (0..h.additionalCount) |_| {
            const a = try record.read_record(alloc, reader);
            try additional.append(alloc, a);
        }

        return Packet{
            .header = h,
            .questions = questions,
            .answers = answers,
            .authorities = authorities,
            .additional = additional,
        };
    }
};

test {
    _ = header;
    _ = util;
}
