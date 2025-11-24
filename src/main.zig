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

    var selected: usize = 0;
    var dir: mods.Dir = .init();
    defer dir.deinit(allocator);

    try dir.create(allocator, true, selected);
    while (true) {
        fmt.print(fmt.CLEAR_SCREEN);

        dir.stat();
        try dir.print(selected);

        const key = try stdin.takeByte();
        if (key == 'q') break;
        if (key == 'k' and selected > 0) selected -= 1;
        if (key == 'j' and selected < dir.list.items.len - 1) selected += 1;
        if (key == 'h') {
            selected = 0;
            dir.level -= 1;
            try dir.create(allocator, true, selected);
        }
        if (key == 'l') {
            dir.level += 1;
            try dir.create(allocator, false, selected);
            selected = 0;
        }
    }

    fmt.flush();
}
