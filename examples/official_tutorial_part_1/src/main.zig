// Tutorial part 1: Hello World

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

const GccJit = @import("gccjit");

fn create_code(ctxt: *GccJit.Context) void {
    // Let's try to inject the equivalent of following function:

    // C form:
    // void
    // greet (const char *name)
    // {
    //    printf ("hello %s\n", name);
    // }

    // C-in-Zig form:
    // fn greet(name: [*:0]const u8) callconv(.C) void {
    //    printf("hello %s\n", name);
    // }

    const void_type: *GccJit.Type = ctxt.getType(.void);
    const const_char_ptr_type: *GccJit.Type = ctxt.getType(.const_char_ptr);
    const param_name: *GccJit.Param = ctxt.newParam(.no_location, const_char_ptr_type, "name");
    const func: *GccJit.Function = ctxt.newFunction(.no_location, .exported, void_type, "greet", @constCast(&[_]*GccJit.Param{param_name}), .not_variadic);

    const param_format: *GccJit.Param = ctxt.newParam(.no_location, const_char_ptr_type, "format");
    const printf_func: *GccJit.Function = ctxt.newFunction(.no_location, .imported, ctxt.getType(.int), "printf", @constCast(&[_]*GccJit.Param{param_format}), .variadic);
    var args: [2]*GccJit.Rvalue = undefined;
    args[0] = ctxt.newStringLiteral("hello %s\n");
    args[1] = param_name.asRvalue();

    const block: *GccJit.Block = func.newBlock(.no_name);

    block.addEval(.no_location, ctxt.newCall(.no_location, printf_func, &args));
    block.endWithVoidReturn(.no_location);
}

pub fn main() !u8 {
    var stderr_buffer: [256]u8 = undefined;
    var stderr_writer = std.fs.File.stderr().writer(&stderr_buffer);
    const stderr = &stderr_writer.interface;
    defer stderr.flush() catch {};

    // Get a "context" object for working with the library.
    const ctxt = GccJit.Context.acquire() catch {
        try stderr.writeAll("NULL ctxt");
        return 1;
    };
    defer ctxt.release();

    // Set some options on the context.
    // Turn this on to see the code being generated, in assembler form.
    ctxt.setBoolOption(.dump_generated_code, false);

    // Populate the context.
    create_code(ctxt);

    // Compile the code.
    const result = ctxt.compile() catch {
        try stderr.writeAll("NULL result");
        return 1;
    };
    defer result.release();

    // Extract the generated code from "result".
    const fn_type = *const fn ([*:0]const u8) callconv(.c) void;
    const greet: fn_type = @ptrCast(result.getCode("greet") catch {
        try stderr.writeAll("NULL greet");
        return 1;
    });

    // Now call the generated function:
    greet("world");
    greet("ZIG!");

    return 0;
}
