const std = @import("std");

const mod = @import("file_parser");
const fmt = mod.fmt;
const tml = mod.tml;

const stdout = fmt.getStdOut();

pub fn main() !void {
    var stdin = fmt.getStdIn();
    const handle: std.fs.File.Handle = fmt.getHandler();

    try tml.enableRaw(handle);
    defer tml.disableRaw(handle);

    fmt.print(fmt.CLEAR_SCREEN);
    fmt.print(fmt.HIDE_CURSOR);
    fmt.flush();
    defer {
        fmt.print(fmt.SHOW_CURSOR);
        fmt.flush();
    }

    var buf: [1024]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buf);
    var level: i32 = 0;

    while (true) {
        fmt.print(fmt.CLEAR_SCREEN);

        writer.end = 0;
        evaluatePath(&writer, level);
        const path = writer.buffer[0..writer.end];
        fmt.printf("path: {s}\n", .{path});

        var dir = try std.fs.cwd().openDir(path, .{ .iterate = true });
        defer dir.close();

        try list(&dir);

        const key = try stdin.takeByte();
        if (key == 'q') break;
        if (key == 'h') level -= 1;
    }

    fmt.flush();
}

fn evaluatePath(w: *std.Io.Writer, level: i32) void {
    if (level == 0) {
        w.writeAll(".") catch {};
        return;
    }

    if (level < 0) {
        const lvl = @abs(level);
        for (0..lvl) |_| {
            w.writeAll("../") catch {};
        }
        return;
    }
}

fn list(dir: *std.fs.Dir) !void {
    var iter = dir.iterate();
    while (try iter.next()) |entry| {
        fmt.printf("{s}\n", .{entry.name});
    }

    fmt.flush();
}
