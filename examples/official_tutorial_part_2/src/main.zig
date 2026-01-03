// Tutorial part 2: Creating a trivial machine code function

// This is port of C file with example from official documentation
// https://gcc.gnu.org/onlinedocs/gcc-12.2.0/jit/intro/tutorial02.html#full-example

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

const GccJit = @import("gccjit");

fn create_code(ctxt: *GccJit.Context) void {
    // Let's try to inject the equivalent of following function:

    // C form:
    // int square (int i)
    // {
    //     return i * i;
    // }

    // C-in-Zig form:
    // fn square(i: c_int) callconv(.c) c_int {
    //     return i * i;
    // }

    const int_type: *GccJit.Type = ctxt.getType(.int);
    const param_i: *GccJit.Param = ctxt.newParam(.no_location, int_type, "i");
    const func: *GccJit.Function = ctxt.newFunction(.no_location, .exported, int_type, "square", @constCast(&[_]*GccJit.Param{param_i}), .not_variadic);

    const block: *GccJit.Block = func.newBlock(.no_name);

    const expr: *GccJit.Rvalue = ctxt.newBinaryOp(.no_location, .mult, int_type, param_i.asRvalue(), param_i.asRvalue());

    block.endWithReturn(.no_location, expr);
}

pub fn main() !u8 {
    var stdout_buffer: [256]u8 = undefined;
    var stdout_writer = std.fs.File.stdout().writer(&stdout_buffer);
    const stdout = &stdout_writer.interface;
    defer stdout.flush() catch {};

    var stderr_buffer: [256]u8 = undefined;
    var stderr_writer = std.fs.File.stderr().writer(&stderr_buffer);
    const stderr = &stderr_writer.interface;
    defer stderr.flush() catch {};

    // Get a "context" object for working with the library.
    const ctxt = GccJit.Context.acquire() catch {
        try stderr.writeAll("NULL ctxt");
        return 0;
    };

    // Set some options on the context.
    // Turn this on to see the code being generated, in assembler form.
    ctxt.setBoolOption(.dump_generated_code, false);

    // Populate the context.
    create_code(ctxt);

    // Compile the code.
    const result = ctxt.compile() catch {
        try stderr.writeAll("NULL result");
        return 0;
    };
    defer result.release();

    //We're done with the context; we can release it:
    ctxt.release();

    // Extract the generated code from "result".
    const fn_ptr: *anyopaque = result.getCode("square") catch {
        try stderr.writeAll("NULL fn_ptr");
        return 0;
    };

    const fn_type = *const fn (c_int) callconv(.c) c_int;
    const square: fn_type = @ptrCast(fn_ptr);
    try stdout.print("result: {}\n", .{square(5)});

    return 0;
}
