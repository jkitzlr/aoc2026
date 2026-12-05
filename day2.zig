const std = @import("std");

// can model this problem using an additive modular group
// I'm far from an expert on group theory but was able to look up the algorithm
// for subtraction (adding the inverse) and then adjust for the "off-by-one"
// when computing distances. Not super rigorous but seems to work.
// And I'd expect the generated code to be branchless.
const Path = struct {
    path: []const u8,
    allocator: std.mem.Allocator,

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

    // TODO: it's not strictly required to do a copy here but simpler to manage own mem
    pub fn init(input: []const u8, allocator: std.mem.Allocator) !Path {
        const buffer = try allocator.alloc(u8, input.len);
        @memcpy(buffer[0..input.len], input);
        return .{
            .path = buffer,
            .allocator = allocator,
        };
    }

    pub fn fromFile(io: std.Io, path: []const u8, allocator: std.mem.Allocator) !Path {
        const cwd = std.Io.Dir.cwd();
        const contents: []const u8 = try cwd.readFileAlloc(io, path, allocator, .unlimited);
        return .{
            .path = contents,
            .allocator = allocator,
        };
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

    pub fn maxDistance(self: Path) !usize {
        var map: std.array_hash_map.Auto(u8, usize) = .empty;
        defer map.deinit(self.allocator);

        for (self.path) |point| {
            if (point == '\n') break;

            const rslt = try map.getOrPutValue(self.allocator, point, 0);
            rslt.value_ptr.* += 1;
        }

        // the loop below will result in an off-by-1 error when starting from r
        // (which for this problem, we know is the case)
        var total: usize = 1;

        // variable used to track the distance between current color and next;
        // if a color is missing, then the distance between prev and next
        // gets decremented as opposed to performing a distance calc
        var dist: usize = 5;

        // being lazy here; since this problem starts at red and we're jumping 5 points
        // each time, already know the optimal sequence
        const seq = [6]u8{ 'r', 'v', 'b', 'g', 'y', 'o' };
        for (seq) |point| {
            if (!map.contains(point)) {
                dist -= 1;
                continue;
            }

            const count = map.get(point) orelse unreachable;
            total += (count - 1) * 6 + dist;

            // reset dist for the next iteration
            dist = 5;
        }

        return total;
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const allocator = init.gpa;

    const path = try Path.fromFile(io, "data/input2.txt", allocator);
    defer path.deinit(allocator);

    const dist = path.calculateDistance();
    std.debug.print("Total distance traveled = {d}\n", .{dist});

    const max_dist = try path.maxDistance();
    std.debug.print("Maximum possible distance = {d}\n", .{max_dist});
}

test "part 1 first example" {
    const allocator = std.testing.allocator;
    const path: Path = try .init("roygbv", allocator);
    defer path.deinit(allocator);

    try std.testing.expectEqual(path.calculateDistance(), 11);
}

test "part 1 second example" {
    const allocator = std.testing.allocator;
    const path: Path = try .init("vbgyor", allocator);
    defer path.deinit(allocator);

    try std.testing.expectEqual(path.calculateDistance(), 30);
}

test "part 1 third example" {
    const allocator = std.testing.allocator;
    const path: Path = try .init("vvvvvv", allocator);
    defer path.deinit(allocator);

    try std.testing.expectEqual(path.calculateDistance(), 35);
}

test "part 2 first example" {
    const allocator = std.testing.allocator;
    const path: Path = try .init("rybryb", allocator);
    defer path.deinit(allocator);

    try std.testing.expectEqual(try path.maxDistance(), 32);
}

test "part 2 second example" {
    const allocator = std.testing.allocator;
    const path: Path = try .init("vrvbvg", allocator);
    defer path.deinit(allocator);

    try std.testing.expectEqual(try path.maxDistance(), 33);
}

test "part 2 third example" {
    const allocator = std.testing.allocator;
    const path: Path = try .init("groovyyoyo", allocator);
    defer path.deinit(allocator);

    try std.testing.expectEqual(try path.maxDistance(), 55);
}

test "part 2 fourth example" {
    const allocator = std.testing.allocator;
    const path: Path = try .init("roygbvroygbvroygbv", allocator);
    defer path.deinit(allocator);

    try std.testing.expectEqual(try path.maxDistance(), 103);
}
