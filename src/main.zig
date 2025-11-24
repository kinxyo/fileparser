const std = @import("std");

const utils = @import("file_parser");
const fmt = utils.fmt;
const tml = utils.tml;

const mods = @import("dir.zig");

const stdout = fmt.getStdOut();

pub fn main() !void {
    var stdin = fmt.getStdIn();
    const handle: std.fs.File.Handle = fmt.getHandler();

    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    try tml.enableRaw(handle);
    defer tml.disableRaw(handle);

    fmt.print(fmt.CLEAR_SCREEN);
    fmt.print(fmt.HIDE_CURSOR);
    fmt.flush();
    defer {
        fmt.print(fmt.SHOW_CURSOR);
        fmt.flush();
    }

    var dir: mods.Dir = try .init(allocator, ".");
    defer dir.deinit();

    // RENDER LOOP
    while (true) {
        fmt.print(fmt.CLEAR_SCREEN);

        try dir.print();

        const key = stdin.takeByte() catch 'q';
        if (key == 'q') break;
        if (key == 'k' and dir.select > 0) dir.select -= 1;
        if (key == 'j' and dir.select < dir.list.len - 1) dir.select += 1;
        if (key == 'l') try dir.navigateFwd();
        if (key == 'h') try dir.navigateBck();
    }

    fmt.flush();
}
