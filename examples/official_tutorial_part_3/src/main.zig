// Tutorial part 3: Loops and variables

// This is port of C file with example from official documentation
// https://gcc.gnu.org/onlinedocs/gcc-12.2.0/jit/intro/tutorial03.html#full-example

// Original description of file:
//
//    Usage example for libgccjit.so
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
    // Simple sum-of-squares, to test conditionals and looping

    // C form:
    // int loop_test (int n)
    // {
    //   int i;
    //   int sum = 0;
    //   for (i = 0; i < n ; i ++)
    //   {
    //     sum += i * i;
    //   }
    //   return sum;
    // }

    // C-in-Zig form:
    // fn loop_test(n: c_int) callconv(.c) c_int {
    //     var i: c_int = 0;
    //     var sum: c_int = 0;
    //     while (i < n) : (i += 1) {
    //         sum += i * i;
    //     return sum;
    // }

    const the_type: *GccJit.Type = ctxt.getType(.int);
    const return_type: *GccJit.Type = the_type;

    const n: *GccJit.Param = ctxt.newParam(.no_location, the_type, "n");
    var params: [1]*GccJit.Param = .{n};
    const func: *GccJit.Function = ctxt.newFunction(.no_location, .exported, return_type, "loop_test", &params, .not_variadic);

    // Build locals:
    const i: *GccJit.Lvalue = func.newLocal(.no_location, the_type, "i");
    const sum: *GccJit.Lvalue = func.newLocal(.no_location, the_type, "sum");

    const b_initial: *GccJit.Block = func.newBlock(.{ .name = "initial" });
    const b_loop_cond: *GccJit.Block = func.newBlock(.{ .name = "loop_cond" });
    const b_loop_body: *GccJit.Block = func.newBlock(.{ .name = "loop_body" });
    const b_after_loop: *GccJit.Block = func.newBlock(.{ .name = "after_loop" });

    // sum = 0;
    b_initial.addAssignment(.no_location, sum, ctxt.zero(the_type));

    // i = 0;
    b_initial.addAssignment(.no_location, i, ctxt.zero(the_type));

    b_initial.endWithJump(.no_location, b_loop_cond);

    // if (i >= n)
    b_loop_cond.endWithConditional(.no_location, ctxt.newComparison(.no_location, .greater_than_or_equals, i.asRvalue(), n.asRvalue()), b_after_loop, b_loop_body);

    // sum += i * i
    b_loop_body.addAssignmentOp(.no_location, sum, .plus, ctxt.newBinaryOp(.no_location, .mult, the_type, i.asRvalue(), i.asRvalue()));

    // i++
    b_loop_body.addAssignmentOp(.no_location, i, .plus, ctxt.one(the_type));

    b_loop_body.endWithJump(.no_location, b_loop_cond);

    // return sum
    b_after_loop.endWithReturn(.no_location, sum.asRvalue());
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
    const ctxt: *GccJit.Context = GccJit.Context.acquire() catch {
        try stderr.writeAll("NULL ctxt");
        return 0;
    };
    defer ctxt.release();

    // Set some options on the context.
    // Turn this on to see the code being generated, in assembler form.
    ctxt.setBoolOption(.dump_generated_code, false);

    // Populate the context.
    create_code(ctxt);

    // Compile the code.
    const result: *GccJit.Result = ctxt.compile() catch {
        try stderr.writeAll("NULL result");
        return 0;
    };
    defer result.release();

    // Extract the generated code from "result".
    const loop_test_fn_type = *const fn (c_int) callconv(.c) c_int;
    const loop_test: loop_test_fn_type = @ptrCast(result.getCode("loop_test") catch {
        try stderr.writeAll("NULL loop_test");
        return 0;
    });

    // Run the generated code.
    const val: c_int = loop_test(10);
    try stdout.print("loop_test returned: {}\n", .{val});

    return 0;
}
