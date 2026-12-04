const std = @import("std");

// can model this problem using an additive module group
// I'm far from an expert on group theory but was able to look up the algorithm
// for subtraction (adding the inverse) and then adjust for the "off-by-one"
// when computing distances. Not super rigorous but seems to work.
// And I'd expect the generated code to be branchless.
const Path = struct {
    path: []const u8,

    const Waypoint = enum {
        red,
        orange,
        yellow,
        green,
        blue,
        violet,

        // probably more efficient just to convert to ints, but maybe doesn't affect
        // emitted code. should probably check that at some point...
        pub fn parse(code: u8) Waypoint {
            // no error handling; know that the inputs will be valid
            return switch (code) {
                'r' => .red,
                'o' => .orange,
                'y' => .yellow,
                'g' => .green,
                'b' => .blue,
                'v' => .violet,
                else => unreachable,
            };
        }
    };

    pub fn fromFile(io: std.Io, path: []const u8, allocator: std.mem.Allocator) !Path {
        const cwd = std.Io.Dir.cwd();
        const contents: []const u8 = try cwd.readFileAlloc(io, path, allocator, .unlimited);
        return .{ .path = contents };
    }

    pub fn deinit(self: Path, allocator: std.mem.Allocator) void {
        allocator.free(self.path);
    }

    pub fn calculateDistance(self: Path) usize {
        var dist: usize = 0;
        var prev: Waypoint = .red;
        var curr: Waypoint = .red;
        for (self.path) |point| {
            if (point == '\n') break;

            curr = Waypoint.parse(point);

            const p: usize = @backingInt(prev);
            const c: usize = @backingInt(curr);

            // key to this algorithm; if c > p, we haven't wrapped around
            dist += (c + (6 - p - 1)) % 6 + 1;

            prev = curr;
        }
        return dist;
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const allocator = init.gpa;

    const path = try Path.fromFile(io, "data/input2.txt", allocator);
    defer path.deinit(allocator);

    const dist = path.calculateDistance();

    std.debug.print("Total distance traveled = {d}\n", .{dist});
}

test "first example from the prompt" {
    const allocator = std.testing.allocator;

    const buffer = try allocator.alloc(u8, 6);
    @memcpy(buffer[0..6], "roygbv");

    const path: Path = .{ .path = buffer };
    defer path.deinit(allocator);

    try std.testing.expectEqual(path.calculateDistance(), 11);
}

test "second example from the prompt" {
    const allocator = std.testing.allocator;

    const buffer = try allocator.alloc(u8, 6);
    @memcpy(buffer[0..6], "vbgyor");

    const path: Path = .{ .path = buffer };
    defer path.deinit(allocator);

    try std.testing.expectEqual(path.calculateDistance(), 30);
}

test "third example from the prompt" {
    const allocator = std.testing.allocator;

    const buffer = try allocator.alloc(u8, 6);
    @memcpy(buffer[0..6], "vvvvvv");

    const path: Path = .{ .path = buffer };
    defer path.deinit(allocator);

    try std.testing.expectEqual(path.calculateDistance(), 35);
}
