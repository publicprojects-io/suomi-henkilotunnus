//! The README's code examples, run as tests so that the README cannot drift from the code.
//! Generated from the same snippets as the README. They import the package as a user would.

const std = @import("std");
const id = @import("suomi_henkilotunnus");

// README: 1. Validate what the user typed
test "validate what the user typed" {
    const typed = "131052-308T";
    if (id.validate(typed)) |kind| {
        // A rule is broken: `kind` names it, and `kind.description()` describes it.
        std.debug.print("rejected: {s}\n", .{kind.description()});
        return error.TestUnexpectedResult;
    }
    // No rule is broken: accept the value.
    try std.testing.expect(id.isValid(typed));
}

// README: 2. Tell the user what is wrong
fn message(kind: id.ErrorKind) []const u8 {
    return switch (kind) {
        .characters => "This number contains characters that are not allowed.",
        .length => "This number has the wrong number of characters.",
        .checksum => "This number looks mistyped: its check digit does not match.",
        .date => "The date of birth in this number is not a real date.",
        .structure => "This number does not follow the issuing rules.",
    };
}

test "tell the user what is wrong" {
    const kind = id.validate("§31052-308T") orelse return error.TestUnexpectedResult;
    try std.testing.expectEqualStrings("This number contains characters that are not allowed.", message(kind));
}

// README: 3. Keep the validated value
test "keep the validated value" {
    const parsed = try id.Identifier.parse("131052-308T");
    try std.testing.expectEqualStrings("131052-308T", parsed.value());
    try std.testing.expectEqual(11, parsed.value().len);
}

// README: 4. Normalize before storing
test "normalize before storing" {
    const typed = "131052-308T";
    var buffer: [id.compactBufferLen(typed.len)]u8 = undefined;
    try std.testing.expectEqualStrings("131052-308T", id.compact(typed, &buffer));

    // Or let an allocator size the buffer.
    const owned = try id.compactAlloc(std.testing.allocator, typed);
    defer std.testing.allocator.free(owned);
    try std.testing.expectEqualStrings("131052-308T", owned);
}

// README: 5. Check many values at once
test "check many values at once" {
    const inputs = [_][]const u8{ "131052-308T", "§31052-308T", "" };
    var accepted: usize = 0;
    var problems: usize = 0;
    for (inputs) |input| {
        if (id.isValid(input)) {
            accepted += 1;
        } else {
            problems += 1;
        }
    }
    try std.testing.expectEqual(1, accepted);
    try std.testing.expectEqual(2, problems);
}

// README: 6. Catch an invalid value
test "catch an invalid value" {
    if (id.Identifier.parse("§31052-308T")) |_| {
        return error.TestUnexpectedResult;
    } else |err| {
        try std.testing.expectEqual(error.Characters, err);
        const kind = id.ErrorKind.fromError(err);
        try std.testing.expectEqual(id.ErrorKind.characters, kind);
        try std.testing.expectEqualStrings("characters that cannot appear in this identifier", kind.description());
    }
}
