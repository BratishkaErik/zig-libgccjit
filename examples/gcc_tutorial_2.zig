// Tutorial part 2: Creating a trivial machine code function

// This is port of C file with example from official documentation
// https://gcc.gnu.org/onlinedocs/gcc-12.2.0/jit/intro/tutorial01.html

// Original description of file:
//
//    Smoketest example for libgccjit.so
//    Copyright (C) 2014-2022 Free Software Foundation, Inc.
//
// This file is part of GCC.
//
// GCC is free software; you can redistribute it and/or modify it
// under the terms of the GNU General Public License as published by
// the Free Software Foundation; either version 3, or (at your option)
// any later version.
//
// GCC is distributed in the hope that it will be useful, but
// WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
// General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with GCC; see the file COPYING3.  If not see
// <http://www.gnu.org/licenses/>.
//
// End of original description.

const std = @import("std");
const GccJit = @import("zig-gccjit");

fn create_code(ctxt: GccJit.Context) void {
    // Let's try to inject the equivalent of following function:

    // C form:
    // int square (int i)
    // {
    //     return i * i;
    // }

    // C-in-Zig form:
    // fn square(i: c_int) callconv(.C) c_int {
    //     return i * i;
    // }

    const int_type: GccJit.Type = ctxt.getType(.int);
    const param_i: GccJit.Param = ctxt.newParam(.no_location, int_type, "i");
    const func: GccJit.Function = ctxt.newFunction(.no_location, .exported, int_type, "square", &.{param_i}, .not_variadic);

    const block = func.newBlock(.no_name);

    const expr: GccJit.RValue = ctxt.newBinaryOp(.no_location, .mult, int_type, param_i.asRvalue(), param_i.asRvalue());

    block.endWithReturn(.no_location, expr);
}

pub fn main() !void {
    const stdout = std.io.getStdOut().writer();
    const stderr = std.io.getStdErr().writer();

    var ctxt: ?GccJit.Context = null;
    var result: ?GccJit.Result = null;
    defer {
        if (ctxt != null) ctxt.?.release();
        if (result != null) result.?.release();
    }

    // Get a "context" object for working with the library.
    ctxt = GccJit.Context.acquire() catch {
        try stderr.print("NULL ctxt", .{});
        return error.NullContext;
    };

    // Set some options on the context.
    // Turn this on to see the code being generated, in assembler form.
    ctxt.?.setBoolOption(.dump_generated_code, false);

    // Populate the context.
    create_code(ctxt.?);

    // Compile the code.
    result = ctxt.?.compile() catch {
        try stderr.print("NULL result", .{});
        return;
    };

    // We're done with the context; we can release it:
    ctxt.?.release();
    ctxt = null;

    // Extract the generated code from "result".
    const fn_ptr: *anyopaque = result.?.getCode("square") catch {
        try stderr.print("NULL fn_ptr", .{});
        return;
    };

    const fn_type = *const fn (c_int) callconv(.C) c_int;
    const square: fn_type = @ptrCast(fn_type, fn_ptr);
    try stdout.print("result: {}\n", .{square(5)});
}
