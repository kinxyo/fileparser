const std = @import("std");

pub const CLEAR_SCREEN = "\x1b[2J\x1b[H";
pub const HIDE_CURSOR = "\x1b[?25l";
pub const SHOW_CURSOR = "\x1b[?25h";

const SIZE = 1024 * 4; //4KB

var buf_r: [SIZE]u8 = undefined;
var buf_w: [SIZE]u8 = undefined;

var reader = std.fs.File.stdin().reader(&buf_r);
var writer = std.fs.File.stdout().writer(&buf_w);

var stdin = &reader.interface;
const stdout = &writer.interface;

pub fn getStdOut() *std.Io.Writer {
    return stdout;
}

pub fn getStdIn() *std.Io.Reader {
    return stdin;
}

pub fn getHandler() std.fs.File.Handle {
    return reader.file.handle;
}

pub fn print(bytes: []const u8) void {
    stdout.writeAll(bytes) catch {};
}

pub fn printf(comptime fmt: []const u8, args: anytype) void {
    stdout.print(fmt, args) catch {};
}

pub fn flush() void {
    stdout.flush() catch {};
}
