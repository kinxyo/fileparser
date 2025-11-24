const std = @import("std");

const mod = @import("file_parser");
const fmt = mod.fmt;

const SIZE = 1024 * 4; //4kb

const Entry = struct {
    kind: std.fs.File.Kind,
    name: []const u8,
};

pub const Dir = struct {
    allocator: std.mem.Allocator,
    buffer: [SIZE]u8 = undefined,
    buffer_end: usize = 0,
    list: []Entry = &[_]Entry{},
    select: usize = 0,

    fn overwritePath(self: *Dir, path: []const u8) void {
        @memcpy(self.buffer[0..path.len], path);
        self.buffer_end = path.len;
    }

    fn updatePath(self: *Dir, path: []const u8) void {
        self.buffer[self.buffer_end] = '/';
        self.buffer_end += 1;

        @memcpy(self.buffer[self.buffer_end .. self.buffer_end + path.len], path);
        self.buffer_end += path.len;
    }

    fn getPath(self: *const Dir) []const u8 {
        return self.buffer[0..self.buffer_end];
    }

    fn updateList(self: *Dir) ![]Entry {
        self.clearList();
        const path = self.getPath();
        var dir = std.fs.cwd().openDir(path, .{ .iterate = true }) catch |err| switch (err) {
            error.FileNotFound => {
                fmt.err("No such file: `{s}`\n", .{path});
                return &[_]Entry{};
            },
            else => {
                fmt.err("Error: `{}`\n", .{err});
                return &[_]Entry{};
            },
        };
        defer dir.close();

        var list: std.ArrayList(Entry) = try .initCapacity(self.allocator, 1024);

        var iter = dir.iterate();
        while (try iter.next()) |entry| {
            const name_copy = try self.allocator.dupe(u8, entry.name);
            try list.append(self.allocator, .{ .kind = entry.kind, .name = name_copy });
        }

        return try list.toOwnedSlice(self.allocator);
    }

    pub fn navigateBck(self: *Dir) !void {
        const path = self.getPath();
        if (path.len == 1 and path[0] == '.') return;

        var delimiter_pos: ?usize = null;
        var counter: usize = path.len - 1;
        while (counter > 0) {
            if (path[counter] == '/') {
                delimiter_pos = counter;
            }
            counter -= 1;
        }

        if (delimiter_pos) |dp| {
            self.buffer_end = dp;
        } else {
            self.overwritePath(".");
        }

        self.list = try self.updateList();
        self.select = 0;
    }

    pub fn navigateFwd(self: *Dir) !void {
        const selected = self.list[self.select];

        if (selected.kind != .directory) {
            return;
        }

        if (self.buffer_end == 1 and self.buffer[0] == '.') {
            self.overwritePath(selected.name);
        } else {
            self.updatePath(selected.name);
        }

        self.list = try self.updateList();
        self.select = 0;
    }

    pub fn init(allocator: std.mem.Allocator, path: []const u8) !Dir {
        var dir: Dir = .{ .allocator = allocator };
        dir.overwritePath(path);
        const list = try dir.updateList();
        dir.list = list;
        return dir;
    }

    pub fn print(self: *const Dir) !void {
        fmt.print("\x1b[32m");
        fmt.print("Path: ");
        fmt.print("\x1b[0m");
        fmt.print("\x1b[97m");
        fmt.print(self.buffer[0..self.buffer_end]);
        fmt.print("\x1b[0m");
        fmt.print("\n");

        for (self.list, 0..) |entry, idx| {
            if (idx == self.select) {
                fmt.print("\x1b[33m");
                fmt.print(entry.name);
                fmt.print("\x1b[0m");
            } else {
                fmt.print(entry.name);
            }

            fmt.print("\x1b[2m");
            fmt.print(" | ");
            fmt.print(@tagName(entry.kind));
            fmt.print("\x1b[0m");
            fmt.print("\n");
        }
        fmt.flush();
    }

    fn clearList(self: *Dir) void {
        for (self.list) |l| {
            self.allocator.free(l.name);
        }
        self.allocator.free(self.list);
    }

    pub fn deinit(self: *Dir) void {
        self.clearList();
    }
};
