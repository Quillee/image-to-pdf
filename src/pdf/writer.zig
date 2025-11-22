const std = @import("std");
const zigimg = @import("zigimg");

pub const PdfWriter = struct {
    allocator: std.mem.Allocator,
    output_path: []const u8,
    objects: std.ArrayList(Object),
    next_object_id: u32,

    const Object = struct {
        id: u32,
        data: []const u8,
    };

    pub fn init(allocator: std.mem.Allocator, output_path: []const u8) !PdfWriter {
        return PdfWriter{
            .allocator = allocator,
            .output_path = output_path,
            .objects = std.ArrayList(Object).init(allocator),
            .next_object_id = 1,
        };
    }

    pub fn deinit(self: *PdfWriter) void {
        for (self.objects.items) |obj| {
            self.allocator.free(obj.data);
        }
        self.objects.deinit();
    }

    pub fn addImagePage(self: *PdfWriter, image: *const zigimg.Image) !void {
        _ = self;
        _ = image;
        return error.NotImplementedErr;
    }

    pub fn write(self: *PdfWriter) !void {
        const file = try std.fs.cwd().createFile(self.output_path, .{});
        defer file.close();

        const writer = file.writer();

        try writer.writeAll("%PDF-1.4\n");
        try writer.writeAll("%âãÏÓ\n");

        const catalog_id = try self.addCatalog();
        const pages_id = try self.addPages();
        _ = try self.addPage(pages_id);

        var byte_offsets = std.ArrayList(u64).init(self.allocator);
        defer byte_offsets.deinit();

        var current_offset: u64 = 0;
        const header = "%PDF-1.4\n%âãÏÓ\n";
        current_offset += header.len;

        for (self.objects.items) |obj| {
            try byte_offsets.append(current_offset);

            const obj_header = try std.fmt.allocPrint(
                self.allocator,
                "{d} 0 obj\n",
                .{obj.id},
            );
            defer self.allocator.free(obj_header);

            try writer.writeAll(obj_header);
            try writer.writeAll(obj.data);
            try writer.writeAll("\nendobj\n");

            current_offset += obj_header.len + obj.data.len + "\nendobj\n".len;
        }

        const xref_offset = current_offset;
        try writer.writeAll("xref\n");
        try writer.print("0 {d}\n", .{self.objects.items.len + 1});
        try writer.writeAll("0000000000 65535 f \n");

        for (byte_offsets.items) |offset| {
            try writer.print("{d:0>10} 00000 n \n", .{offset});
        }

        try writer.writeAll("trailer\n");
        try writer.print("<< /Size {d} /Root {d} 0 R >>\n", .{ self.objects.items.len + 1, catalog_id });
        try writer.writeAll("startxref\n");
        try writer.print("{d}\n", .{xref_offset});
        try writer.writeAll("%%EOF\n");
    }

    fn addObject(self: *PdfWriter, data: []const u8) !u32 {
        const id = self.next_object_id;
        self.next_object_id += 1;

        const owned_data = try self.allocator.dupe(u8, data);
        try self.objects.append(.{ .id = id, .data = owned_data });

        return id;
    }

    fn addCatalog(self: *PdfWriter) !u32 {
        const catalog = "<< /Type /Catalog /Pages 2 0 R >>";
        return try self.addObject(catalog);
    }

    fn addPages(self: *PdfWriter) !u32 {
        const pages = "<< /Type /Pages /Kids [3 0 R] /Count 1 >>";
        return try self.addObject(pages);
    }

    fn addPage(self: *PdfWriter, pages_id: u32) !u32 {
        const page = try std.fmt.allocPrint(
            self.allocator,
            "<< /Type /Page /Parent {d} 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << >> >>",
            .{pages_id},
        );
        defer self.allocator.free(page);

        const page_id = try self.addObject(page);

        const content = "BT /F1 12 Tf 100 700 Td (Image to PDF - Work in Progress) Tj ET";
        _ = try self.addObject(content);

        return page_id;
    }
};
