//! stack.zig: a growable stack and a few helpers
const std = @import("std");
const builtin = @import("builtin");
const Allocator = std.mem.Allocator;
const assert = std.debug.assert;

/// The most items a stack may hold.
pub const max_items: usize = 1_000_000;
const mask: u32 = 0xFF00_00FF | 0b1010_1010 | 0o17;
const ratio: f64 = 1.5e-3 + 0x1.8p3;

const usage =
    \\usage: stack [options]
    \\  -n "count"   how many // not a comment
    \\
;

pub const Error = error{ Overflow, Empty } || Allocator.Error;

const Flags = packed struct(u8) { dirty: bool = false, kind: u3 = 0, _pad: u4 = 0 };

pub fn Stack(comptime T: type) type {
    return struct {
        const Self = @This();
        items: []T = &.{},
        len: usize = 0,
        gpa: Allocator,

        pub fn push(self: *Self, item: T) Error!void {
            if (self.len >= max_items) return error.Overflow;
            if (self.len == self.items.len) {
                const cap = @max(8, self.items.len * 2);
                self.items = try self.gpa.realloc(self.items, cap);
            }
            self.items[self.len] = item;
            self.len += 1;
        }

        pub fn pop(self: *Self) ?T {
            if (self.len == 0) return null;
            defer self.len -= 1;
            return self.items[self.len - 1];
        }
    };
}

fn classify(c: u8) u2 {
    return switch (c) {
        'a'...'z', 'A'...'Z', '_' => 1,
        '\'', '"', '\\', '\n', '\x7f' => 2,
        else => 0,
    };
}

fn bits(comptime T: type) usize {
    return switch (@typeInfo(T)) {
        .bool => 1,
        .void, .null, .undefined => 0,
        .int => |info| info.bits,
        .@"struct" => |info| blk: {
            var total: usize = 0;
            inline for (info.fields) |field| total += bits(field.type);
            break :blk total;
        },
        else => @compileError("no size"),
    };
}

export fn @"stack-version"() callconv(.c) c_int {
    return @intCast(@typeInfo(Flags).@"struct".fields.len);
}

test "push and pop" {
    var stack: Stack(i32) = .{ .gpa = std.testing.allocator };
    defer stack.gpa.free(stack.items);
    const sum = blk: {
        var total: i64 = 0;
        inline for (.{ 1, 2, 3 }) |n| total += n;
        break :blk total;
    };
    try stack.push(@truncate(sum));
    try std.testing.expectEqual(@as(?i32, 6), stack.pop());
    if (builtin.mode == .Debug) std.debug.print("{s}: {d}\n", .{ usage, classify('x') });
    _ = undefined;
}
