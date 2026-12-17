const std = @import("std");

const Allocator = std.mem.Allocator;
const Io = std.Io;

const Forest = struct {
    // the length of one side of the square forest grid
    size: usize,
    // mask that stores if a given location has a tree
    map: []const bool,
    // array of positions of trees
    trees: []const isize,

    pub fn init(gpa: Allocator, input: []const u8, size: usize) !Forest {
        var map = try gpa.alloc(bool, size * size);
        errdefer gpa.free(map);

        var list: std.ArrayList(isize) = .empty;
        errdefer list.deinit(gpa);

        var pos: isize = 0;
        for (input) |symbol| {
            if (symbol == '\n') continue;

            if (symbol == '#') {
                map[@intCast(pos)] = true;
                try list.append(gpa, pos);
            } else {
                map[@intCast(pos)] = false;
            }

            pos += 1;
        }

        const trees = try list.toOwnedSlice(gpa);

        return .{
            .size = size,
            .map = map,
            .trees = trees,
        };
    }

    pub fn fromFile(io: Io, gpa: Allocator, path: []const u8) !Forest {
        const cwd = std.Io.Dir.cwd();

        const input: []const u8 = try cwd.readFileAlloc(io, path, gpa, .unlimited);
        defer gpa.free(input);

        const size = std.mem.findScalar(u8, input, '\n') orelse unreachable;
        return init(gpa, input, size);
    }

    pub fn deinit(self: Forest, gpa: Allocator) void {
        gpa.free(self.map);
        gpa.free(self.trees);
    }

    // TODO: feels like there has to be a better way than this hacky and
    // assumption-heavy dynamic programming approach...
    pub fn countSquares(self: Forest) struct { usize, usize } {
        var part1: usize = 0;
        var part2: usize = 0;
        for (0..self.trees.len, self.trees) |i, pos| {
            const r1, const c1 = self.pointFromPos(pos);
            if (i == self.trees.len - 1) break;
            for (i + 1..self.trees.len) |j| {
                const r2, const c2 = self.pointFromPos(self.trees[j]);
                const dr = r2 - r1;
                const dc = c2 - c1;

                // avoid double counting
                if (!(dc > 0 and dr >= 0)) continue;

                // if the implied position can't exist then move on
                const tree3 = self.addDiagonal(pos, dc, -dr) orelse continue;
                const tree4 = self.addDiagonal(self.trees[j], dc, -dr) orelse continue;

                if (!(self.map[@intCast(tree3)] and self.map[@intCast(tree4)])) continue;

                // if the implied trees are present, then we have a possible rotated square
                part2 += 1;

                // std.debug.print(
                //     "t1={d}, t2={d}, t3={d}, t4={d}, dr={d}, dc={d}\n",
                //     .{ pos, self.trees[j], tree3, tree4, dr, dc },
                // );

                // if tree1-tree2 edge is horizontally-aligned, it's not rotated
                if (dr == 0) part1 += 1;
            }
        }

        return .{ part1, part2 };
    }

    inline fn pointFromPos(self: Forest, pos: isize) struct { isize, isize } {
        const r = self.rowFromPos(pos);
        const c = self.colFromPos(pos);
        return .{ r, c };
    }

    inline fn rowFromPos(self: Forest, pos: isize) isize {
        const size: isize = @intCast(self.size);
        return @divTrunc(pos, size);
    }

    inline fn colFromPos(self: Forest, pos: isize) isize {
        const size: isize = @intCast(self.size);
        return @rem(pos, size);
    }

    inline fn addRows(self: Forest, pos: isize, rows: isize) ?isize {
        const size: isize = @intCast(self.size);
        const rslt = pos + rows * size;
        return if (rslt >= size * size or rslt < 0) null else rslt;
    }

    inline fn addCols(self: Forest, pos: isize, cols: isize) ?isize {
        const size: isize = @intCast(self.size);
        const col = self.colFromPos(pos);
        const overflow = cols >= (size - col);
        const underflow = col + cols < 0;
        return if (overflow or underflow) null else pos + cols;
    }

    inline fn addDiagonal(self: Forest, pos: isize, rows: isize, cols: isize) ?isize {
        const newRow = self.addRows(pos, rows) orelse return null;
        const rslt = self.addCols(newRow, cols) orelse return null;
        return rslt;
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;

    const forest = try Forest.fromFile(io, gpa, "data/input3.txt");
    defer forest.deinit(gpa);

    const part1, const part2 = forest.countSquares();

    std.debug.print("Answer to Part1 is: {d}\n", .{part1});
    std.debug.print("Answer to Part2 is: {d}\n", .{part2});
}

test "part 1 example 1" {
    const gpa = std.testing.allocator;
    const input =
        \\#.#.#
        \\.....
        \\#.#.#
        \\.....
        \\#.#.#
    ;
    const size: usize = 5;
    const forest = try Forest.init(gpa, input, size);
    defer forest.deinit(gpa);

    try std.testing.expectEqual(forest.countSquares()[0], 5);
}

test "part 1 example 2" {
    const gpa = std.testing.allocator;
    const input =
        \\#####
        \\#####
        \\#####
        \\#####
        \\#####
    ;
    const size: usize = 5;
    const forest = try Forest.init(gpa, input, size);
    defer forest.deinit(gpa);

    try std.testing.expectEqual(forest.countSquares()[0], 30);
}

test "part 1 example 3" {
    const gpa = std.testing.allocator;
    const input =
        \\.##..
        \\.##.#
        \\.....
        \\#.##.
        \\..##.
    ;
    const size: usize = 5;
    const forest = try Forest.init(gpa, input, size);
    defer forest.deinit(gpa);

    try std.testing.expectEqual(forest.countSquares()[0], 2);
}

test "part 2 example 1" {
    const gpa = std.testing.allocator;
    const input =
        \\#..#..#
        \\.......
        \\.......
        \\#..#..#
        \\.......
        \\.......
        \\#..#..#
    ;
    const size: usize = 7;
    const forest = try Forest.init(gpa, input, size);
    defer forest.deinit(gpa);

    try std.testing.expectEqual(forest.countSquares()[1], 6);
}

test "part 2 example 2" {
    const gpa = std.testing.allocator;
    const input =
        \\..#....
        \\....#..
        \\.#....#
        \\...#...
        \\#....#.
        \\..#....
        \\....#..
    ;
    const size: usize = 7;
    const forest = try Forest.init(gpa, input, size);
    defer forest.deinit(gpa);

    try std.testing.expectEqual(forest.countSquares()[1], 6);
}

test "part 2 example 3" {
    const gpa = std.testing.allocator;
    const input =
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    ;
    const size: usize = 5;
    const forest = try Forest.init(gpa, input, size);
    defer forest.deinit(gpa);

    try std.testing.expectEqual(forest.countSquares()[1], 5);
}

test "part 2 example 4" {
    const gpa = std.testing.allocator;
    const input =
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
    ;
    const size: usize = 7;
    const forest = try Forest.init(gpa, input, size);
    defer forest.deinit(gpa);

    try std.testing.expectEqual(forest.countSquares()[1], 196);
}

test "add diagonal to (0,0)" {
    const gpa = std.testing.allocator;
    const input =
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    ;
    const size: usize = 5;
    const forest = try Forest.init(gpa, input, size);
    defer forest.deinit(gpa);

    try std.testing.expectEqual(forest.addDiagonal(0, 1, -1), null);
}
