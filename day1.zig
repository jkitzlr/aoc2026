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

const SortOrder = enum {
    ascending,
    descending,
};

fn frequencySorted(data: []const u32, allocator: std.mem.Allocator, order: SortOrder) ![]u32 {
    // map items to their counts
    var map: std.array_hash_map.Auto(u32, usize) = .empty;
    defer map.deinit(allocator);

    for (data) |num| {
        const res = try map.getOrPutValue(allocator, num, 0);
        res.value_ptr.* += 1;
    }

    // sort the elements based on count
    // TODO: should conditionally generate the struct, avoid elementwise checks
    const Context = struct {
        values: []const usize,
        order: SortOrder,

        pub fn lessThan(ctx: @This(), a: usize, b: usize) bool {
            return switch (ctx.order) {
                .ascending => ctx.values[a] < ctx.values[b],
                .descending => ctx.values[a] > ctx.values[b],
            };
        }
    };
    map.sort(Context{ .values = map.values(), .order = order });

    // return the corresponding keys in sorted order
    return allocator.dupe(u32, map.keys());
}

const AppError = error{InvalidInput};

fn parseArg(args: []const [:0]const u8) AppError!SortOrder {
    if (args.len != 2) {
        std.debug.print("Must provide a value for sort order!", .{});
        return AppError.InvalidInput;
    }
    const arg = args[1];

    // this formatting, ick
    return if (std.mem.eql(u8, arg, "ascending")) SortOrder.ascending else if (std.mem.eql(u8, arg, "descending")) SortOrder.descending else AppError.InvalidInput;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    var gpa: std.heap.DebugAllocator(.{}) = .init;
    defer _ = gpa.deinit();

    const allocator = gpa.allocator();

    const args = try init.minimal.args.toSlice(allocator);
    defer allocator.free(args);

    const order = try parseArg(args);

    var list: std.ArrayList(u32) = .empty;
    errdefer list.deinit(allocator);

    try readFile(io, "data/input1.txt", &list, allocator);

    const data: []u32 = try list.toOwnedSlice(allocator);
    defer allocator.free(data);

    const freq = try frequencySorted(data, allocator, order);
    defer allocator.free(freq);

    var result: u32 = 1;
    for (0..3) |i| {
        result *= freq[i];
    }

    std.debug.print(
        "The product of the top 3 elements are: {d}\n",
        .{result},
    );
}
