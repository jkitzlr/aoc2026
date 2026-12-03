const std = @import("std");

fn readFile(
    io: std.Io,
    path: []const u8,
    output: *std.ArrayList(u32),
    allocator: std.mem.Allocator,
) !void {
    const file = try std.Io.Dir.cwd().openFile(io, path, .{});
    defer file.close(io);

    var buf: [10240]u8 = undefined;
    var reader = file.reader(io, &buf);

    while (try reader.interface.takeDelimiter('\n')) |line| {
        const value = try std.fmt.parseInt(u32, line, 10);
        try output.append(allocator, value);
    }
}

fn frequencySorted(data: []const u32, allocator: std.mem.Allocator) ![]u32 {
    // map items to their counts
    var map: std.array_hash_map.Auto(u32, usize) = .empty;
    defer map.deinit(allocator);

    for (data) |num| {
        const res = try map.getOrPutValue(allocator, num, 0);
        res.value_ptr.* += 1;
    }

    // sort the elements based on count
    const Context = struct {
        values: []const usize,

        pub fn lessThan(ctx: @This(), a: usize, b: usize) bool {
            return ctx.values[a] > ctx.values[b];
        }
    };
    map.sort(Context{ .values = map.values() });

    // return the corresponding keys in sorted order
    return allocator.dupe(u32, map.keys());
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    var gpa: std.heap.DebugAllocator(.{}) = .init;
    defer _ = gpa.deinit();

    const allocator = gpa.allocator();

    var list: std.ArrayList(u32) = .empty;
    errdefer list.deinit(allocator);

    try readFile(io, "data/input1.txt", &list, allocator);

    const data: []u32 = try list.toOwnedSlice(allocator);
    defer allocator.free(data);

    // std.debug.print("data[0] = {d}\n", .{data[0]});

    const freq = try frequencySorted(data, allocator);
    defer allocator.free(freq);

    var result: u32 = 1;
    for (0..3) |i| {
        result *= freq[i];
    }

    std.debug.print(
        "The product of the 3 most-occurring elements are: {d}\n",
        .{result},
    );
}
