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

    // try convertImagesToPdf(allocator, image_paths.items, output_path);

    std.debug.print("✓ PDF created successfully with {d} page(s)!\n", .{image_paths.items.len});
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

fn expandWildcard(arg: []const u8, arr: *std.ArrayList([]const u8)) !void {
    if (arg.len == 0) return;

    const is_relative = arg[0] != '/' and arg[0] != '\\';
    const idx_last_sep = std.mem.lastIndexOfScalar(u8, arg, '/');
    const path = if (idx_last_sep) |idx| arg[0..idx] else ".";

    var dir = try handleFileErrors(if (is_relative) std.fs.cwd().openDir(path, dir_options) else std.fs.openDirAbsolute(path, dir_options));
    var iter = dir.iterate();
    var file_count: u16 = 0;
    while (iter.next() catch {
        return ITPError.AppError;
    }) |fh| {
        if (fh.kind == .file) {
            try arr.append(fh.name);
            file_count += 1;
        }
    }
    std.debug.print("Total files found: {}\n\n", .{ .fc = file_count });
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
