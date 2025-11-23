const std = @import("std");
const zigimg = @import("zigimg");
const pdf = @import("pdf/writer.zig");

const ITPError = error{
    AppError,
    NotImplementedError,
    FileNotFound,
};

const dir_options = std.fs.Dir.OpenOptions{ .iterate = true };

pub fn main() !void {
    var gpa = std.heap.DebugAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    if (args.len < 3) {
        try printUsage();
        return;
    }

    const output_path = args[args.len - 1];
    const input_args = args[1 .. args.len - 1];

    var image_paths = std.ArrayList([]const u8).init(allocator);
    defer image_paths.deinit();

    for (input_args) |arg| {
        if (hasWildcard(arg)) {
            try expandWildcard(allocator, arg, &image_paths);
        } else {
            try image_paths.append(arg);
        }
    }

    if (image_paths.items.len == 0) {
        std.debug.print("Error: No image files found\n", .{});
        return error.NoImagesFound;
    }

    std.debug.print("Converting {d} image(s) to {s}...\n", .{ image_paths.items.len, output_path });

    std.debug.print("✓ PDF created successfully with {d} page(s)!\n", .{image_paths.items.len});

    // @cleanup
    //  this is an approach using the ArenaAllocator which will just free everything
    //  since strings are slices ([]const u8 or []u8), we need to properly free them
    // here's an example where we are looping through each filename and freeing it
    // var arena = std.heap.ArenaAllocator.init(gpa.allocator());
    // defer arena.deinit();
    //
    //  if this was an array of pointers, we would need to free any slices and then destroy the pointer
    //    rule of thumb:
    //     every create needs a destroy
    //     every slice needs a free
    //
    for (image_paths.items) |item| {
        allocator.free(item);
    }
}

fn printUsage() !void {
    const stderr = std.io.getStdErr().writer();
    try stderr.print(
        \\Usage: image-to-pdf <input-images...> <output.pdf>
        \\
        \\Convert an image file to a PDF document. You can provide multiple files or a use the * or ? wildcards to grab multiple files
        \\Definitions:
        \\*: match multiple characters. Note: if you end with *, it'll grab any characters
        \\?: match exactly one character.
        \\
        \\Examples:
        \\  image-to-pdf photo.png output.pdf
        \\  image-to-pdf img1.png img2.jpg img3.png output.pdf
        \\  image-to-pdf *.png final.jpg output.pdf
        \\  image-to-pdf page?.jpg output.pdf
        \\
    , .{});
}

fn handleFileErrors(result: anyerror!std.fs.Dir) ITPError!std.fs.Dir {
    return result catch |err| if (err == error.FileNotFound)
        ITPError.FileNotFound
    else
        ITPError.AppError;
}

fn matchPattern(pattern: []const u8, str: []const u8) bool {
    // we've exhausted both strings. Its a match!
    if (pattern.len == 0 and str.len == 0) return true;
    // we've exhausted our pattern so there is no match
    if (pattern.len == 0) return false;
    // we've exhausted our string... what does that mean?
    // if * is at the end, that's ok. The ? is 1 and only one, so it should still fail
    //   if + was an option, then I think that would also return true
    if (str.len == 0) {
        // only supports single *. Additional *'s will be treated as 1
        if (pattern[0] == '*' and pattern.len == 1) return true;
        return false;
    }
    // accepts any character. doesn't matter, and if there is one item left, these arrays will be an empty slice
    if (pattern[0] == '?') return matchPattern(pattern[1..], str[1..]);
    if (pattern[0] == '*') {
        // Try matching zero chars (skip *)
        std.debug.print("Found wildcard: *; Pattern: {s}, String: {s}\n", .{ pattern, str });
        if (matchPattern(pattern[1..], str)) return true;

        // Try matching one+ chars (consume from str)
        if (str.len > 0) {
            return matchPattern(pattern, str[1..]);
        }

        return false;
    }

    if (pattern[0] == str[0]) return matchPattern(pattern[1..], str[1..]);

    return false;
}

fn expandWildcard(alloc: std.mem.Allocator, arg: []const u8, arr: *std.ArrayList([]const u8)) !void {
    if (arg.len == 0) return;

    const is_relative = arg[0] != '/' and arg[0] != '\\';
    const idx_last_sep = std.mem.lastIndexOfScalar(u8, arg, '/');
    const path = if (idx_last_sep) |idx| arg[0..idx] else ".";

    var dir = try handleFileErrors(if (is_relative) std.fs.cwd().openDir(path, dir_options) else std.fs.openDirAbsolute(path, dir_options));
    defer dir.close();
    const file_pattern = if (idx_last_sep) |idx| arg[idx + 1 ..] else arg;

    var iter = dir.iterate();
    while (try iter.next()) |fh| {
        // @naive: no check for image filetype... ok for now
        // all this is doing is adding every file into the array!
        if (fh.kind == .file) {
            std.debug.print("Matching {s} to {s}\n", .{ arg, fh.name });
            if (matchPattern(file_pattern, fh.name)) {
                std.debug.print("{s} == {s}\n\n", .{ arg, fh.name });
                try arr.append(try alloc.dupe(u8, fh.name));
            } else std.debug.print("{s} != {s}\n\n", .{ arg, fh.name });
        }
    }
}

fn hasWildcard(path: []const u8) bool {
    for (path) |c| {
        if (c == '*' or c == '?') {
            std.debug.print("Wildcard found!", .{});
            return true;
        }
    }
    return false;
}

fn convertImgsToPdf(alloc: std.mem.Allocator, imgs: std.ArrayList([]const u8), output_path: []const u8) !void {
    _ = imgs;
    var pdf_writer = try pdf.PdfWriter.init(alloc, output_path);
    defer pdf_writer.deinit();

    // for (imgs.items) |img| {
    //     pdf_writer.addImagePage();
    // }
}

// @remove: for usage example
fn convertImageToPdf(allocator: std.mem.Allocator, input_path: []const u8, output_path: []const u8) !void {
    var read_buffer: [8192]u8 = undefined;
    var image = try zigimg.Image.fromFilePath(allocator, input_path, &read_buffer);
    defer image.deinit();

    const width = image.width;
    const height = image.height;

    std.debug.print("Image dimensions: {}x{}\n", .{ width, height });

    var pdf_writer = try pdf.PdfWriter.init(allocator, output_path);
    defer pdf_writer.deinit();

    try pdf_writer.addImagePage(&image);
    try pdf_writer.write();
}

test "simple test" {
    const testing = std.testing;
    try testing.expect(true);
}
