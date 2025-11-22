const std = @import("std");

var original: std.posix.termios = undefined;

pub fn enableRaw(handle: std.fs.File.Handle) !void {
    original = try std.posix.tcgetattr(handle);

    var raw = original;
    raw.lflag.ECHO = false;
    raw.lflag.ICANON = false;

    try std.posix.tcsetattr(handle, .FLUSH, raw);
}

pub fn disableRaw(handle: std.fs.File.Handle) void {
    std.posix.tcsetattr(handle, .FLUSH, original) catch {};
}
