const std = @import("std");

const mod = @import("file_parser");
const fmt = mod.fmt;

const SIZE = 1024 * 4; //4kb

pub const Dir = struct {
    level: i32 = 0,
    buffer: [SIZE]u8 = undefined,
    buffer_end: usize = 0,
    list: std.ArrayList([]u8) = .empty,

    pub fn init() Dir {
        return .{};
    }

    pub fn getCurrentPath(self: *const Dir) []const u8 {
        return self.buffer[0..self.buffer_end];
    }

    pub fn stat(self: *const Dir) void {
        fmt.printf("\x1b[32mlevel:\x1b[0m \x1b[97m{d}\x1b[0m", .{self.level});
        fmt.printf(" | ", .{});
        fmt.printf("\x1b[32mpath:\x1b[0m \x1b[97m{s}\x1b[0m", .{self.buffer[0..self.buffer_end]});
        fmt.printf("\n\n", .{});
    }

    fn moveBackwards(self: *Dir) void {
        if (self.level == 0) {
            self.buffer[0] = '.';
            self.buffer_end = 1;
            return;
        }

        if (self.level < 0) {
            const lvl = @abs(self.level);
            var checkpoint: usize = 0;
            for (0..lvl) |_| {
                @memcpy(self.buffer[checkpoint..(checkpoint + 3)], "../");
                checkpoint += 3;
            }
            self.buffer_end = checkpoint;
            return;
        }
    }

    fn moveForward(self: *Dir, selected: usize) void {
        const into_dir = self.list.items[selected];

        if (self.level - 1 == 0) {
            @memcpy(self.buffer[0..into_dir.len], into_dir);
            self.buffer_end = into_dir.len;
            return;
        }

        // Append dirname to current path
        @memcpy(self.buffer[self.buffer_end .. self.buffer_end + into_dir.len], into_dir);
        self.buffer_end += into_dir.len;

        // Add trailing slash
        self.buffer[self.buffer_end] = '/';
        self.buffer_end += 1;
    }

    pub fn create(self: *Dir, allocator: std.mem.Allocator, bwd: bool, selected: usize) !void {
        var path: []const u8 = undefined;
        if (bwd) {
            self.moveBackwards();
            path = self.getCurrentPath();
        } else {
            self.moveForward(selected);
            path = self.getCurrentPath();
        }
        var dir = std.fs.cwd().openDir(path, .{ .iterate = true }) catch |err| switch (err) {
            error.FileNotFound => {
                fmt.printf("File not found for path: `{s}`\n", .{path});
                fmt.flush();
                return;
            },
            else => {
                fmt.printf("Crash: {}\n", .{err});
                fmt.flush();
                return;
            },
        };
        defer dir.close();

        self.clearList(allocator);
        self.list.clearRetainingCapacity();
        var iter = dir.iterate();
        while (try iter.next()) |i| {
            const entry = try allocator.dupe(u8, i.name);
            try self.list.append(allocator, entry);
        }
    }

    pub fn print(self: *const Dir, selected: usize) !void {
        for (self.list.items, 0..) |entry, idx| {
            if (idx == selected) {
                fmt.printf("\x1b[33m{s}\x1b[0m\n", .{entry});
            } else {
                if (entry[0] == '.') {
                    fmt.printf("\x1b[2m{s}\x1b[0m\n", .{entry});
                } else {
                    fmt.printf("{s}\n", .{entry});
                }
            }
        }
        fmt.flush();
    }

    fn clearList(self: *Dir, allocator: std.mem.Allocator) void {
        for (self.list.items) |i| {
            allocator.free(i);
        }
    }

    pub fn deinit(self: *Dir, allocator: std.mem.Allocator) void {
        self.clearList(allocator);
        self.list.deinit(allocator);
    }
};
