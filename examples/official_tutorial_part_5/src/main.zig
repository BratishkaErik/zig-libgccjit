// Tutorial part 5: Implementing an Ahead-of-Time compiler

// This is port of C file with example from official documentation
// https://gcc.gnu.org/onlinedocs/gcc-12.2.0/jit/intro/tutorial05.html

const std = @import("std");

const GccJit = @import("gccjit");

// A compiler for the "bf" language.

// /* Make "main" function:
//      int
//      main (int argc, char **argv)
//      {
//        ...
//      }
// */

fn make_main(ctxt: *GccJit.Context) *GccJit.Function {
    const int_type: *GccJit.Type = ctxt.getType(.int);
    const param_argc = ctxt.newParam(.no_location, int_type, "argc");
    const char_ptr_ptr_type: *GccJit.Type = ctxt.getType(.char).getPointer().getPointer();
    const param_argv: *GccJit.Param = ctxt.newParam(.no_location, char_ptr_ptr_type, "argv");
    var params: [2]*GccJit.Param = .{ param_argc, param_argv };
    const func_main: *GccJit.Function = ctxt.newFunction(.no_location, .exported, int_type, "main", &params, .not_variadic);
    return func_main;
}

pub const MAX_OPEN_PARENS = 16;

const bf_compiler = struct {
    filename: [:0]const u8,
    line: c_int,
    column: c_int,

    ctxt: *GccJit.Context,

    void_type: *GccJit.Type,
    int_type: *GccJit.Type,
    byte_type: *GccJit.Type,
    array_type: *GccJit.Type,

    func_getchar: *GccJit.Function,
    func_putchar: *GccJit.Function,

    func: *GccJit.Function,
    curblock: *GccJit.Block,

    int_zero: *GccJit.Rvalue,
    int_one: *GccJit.Rvalue,
    byte_zero: *GccJit.Rvalue,
    byte_one: *GccJit.Rvalue,
    data_cells: *GccJit.GlobalLvalue,
    idx: *GccJit.Lvalue,

    num_open_parens: u8, // actually c_int but we have MAX_OPEN_PARENS equal to 16 so...
    paren_test: [MAX_OPEN_PARENS]*GccJit.Block,
    paren_body: [MAX_OPEN_PARENS]*GccJit.Block,
    paren_after: [MAX_OPEN_PARENS]*GccJit.Block,
};

/// Bail out, with a message on stderr.
fn fatal_error(bfc: *const bf_compiler, msg: [:0]const u8) noreturn {
    std.debug.panic("{s}:{}:{}: {s}", .{ bfc.filename, bfc.line, bfc.column, msg });
}

/// Get "data_cells[idx]" as an lvalue.
fn bf_get_current_data(bfc: *const bf_compiler, loc: GccJit.Location) *GccJit.Lvalue {
    return bfc.ctxt.newArrayAccess(loc, bfc.data_cells.toLvalue().asRvalue(), bfc.idx.asRvalue());
}

/// Get "data_cells[idx] == 0" as a boolean rvalue.
fn bf_current_data_is_zero(bfc: *const bf_compiler, loc: GccJit.Location) *GccJit.Rvalue {
    return bfc.ctxt.newComparison(loc, .equals, bf_get_current_data(bfc, loc).asRvalue(), bfc.byte_zero);
}

/// Compile one bf character.
fn bf_compile_char(bfc: *bf_compiler, ch: u8) void {
    const loc: GccJit.Location = bfc.ctxt.newLocation(bfc.filename, bfc.line, bfc.column);

    // Turn this on to trace execution, by injecting putchar ()
    // of each source char.
    if (false) {
        const arg: *GccJit.Rvalue = bfc.ctxt.newRvalueFromInt(bfc.int_type, ch);
        const call: *GccJit.Rvalue = bfc.ctxt.newCall(loc, bfc.func_putchar, @constCast(&[_]*GccJit.Rvalue{arg}));
        bfc.curblock.addEval(loc, call);
    }

    switch (ch) {
        '>' => {
            bfc.curblock.addComment(loc, "'>': idx += 1;");
            bfc.curblock.addAssignmentOp(loc, bfc.idx, .plus, bfc.int_one);
        },

        '<' => {
            bfc.curblock.addComment(loc, "'<': idx -= 1;");
            bfc.curblock.addAssignmentOp(loc, bfc.idx, .minus, bfc.int_one);
        },

        '+' => {
            bfc.curblock.addComment(loc, "'+': data[idx] += 1;");
            bfc.curblock.addAssignmentOp(loc, bf_get_current_data(bfc, loc), .plus, bfc.byte_one);
        },

        '-' => {
            bfc.curblock.addComment(loc, "'-': data[idx] -= 1;");
            bfc.curblock.addAssignmentOp(loc, bf_get_current_data(bfc, loc), .minus, bfc.byte_one);
        },

        '.' => {
            const arg: *GccJit.Rvalue = bfc.ctxt.newCast(loc, bf_get_current_data(bfc, loc).asRvalue(), bfc.int_type);
            const call: *GccJit.Rvalue = bfc.ctxt.newCall(loc, bfc.func_putchar, @constCast(&[_]*GccJit.Rvalue{arg}));
            bfc.curblock.addComment(loc, "'.': putchar ((int)data[idx]);");
            bfc.curblock.addEval(loc, call);
        },

        ',' => {
            const call: *GccJit.Rvalue = bfc.ctxt.newCall(loc, bfc.func_getchar, &.{});
            bfc.curblock.addComment(loc, "',': data[idx] = (unsigned char)getchar ();");
            bfc.curblock.addAssignment(loc, bf_get_current_data(bfc, loc), bfc.ctxt.newCast(loc, call, bfc.byte_type));
        },

        '[' => {
            const loop_test: *GccJit.Block = bfc.func.newBlock(.no_name);
            const on_zero: *GccJit.Block = bfc.func.newBlock(.no_name);
            const on_non_zero: *GccJit.Block = bfc.func.newBlock(.no_name);

            if (bfc.num_open_parens == MAX_OPEN_PARENS)
                fatal_error(bfc, "too many open parens");

            bfc.curblock.endWithJump(loc, loop_test);

            loop_test.addComment(loc, "'['");
            loop_test.endWithConditional(loc, bf_current_data_is_zero(bfc, loc), on_zero, on_non_zero);
            bfc.paren_test[bfc.num_open_parens] = loop_test;
            bfc.paren_body[bfc.num_open_parens] = on_non_zero;
            bfc.paren_after[bfc.num_open_parens] = on_zero;
            bfc.num_open_parens += 1;
            bfc.curblock = on_non_zero;
        },

        ']' => {
            bfc.curblock.addComment(loc, "']'");
            if (bfc.num_open_parens == 0) {
                fatal_error(bfc, "mismatching parens");
            }
            bfc.num_open_parens -= 1;
            bfc.curblock.endWithJump(loc, bfc.paren_test[bfc.num_open_parens]);
            bfc.curblock = bfc.paren_after[bfc.num_open_parens];
        },

        '\n' => {
            bfc.line += 1;
            bfc.column = 0;
        },
        else => {},
    }

    if (ch != '\n') {
        bfc.column += 1;
    }
}

/// Compile the given .bf file into a gcc_jit_context, containing a
/// single "main" function suitable for compiling into an executable.
fn bf_compile(filename: [:0]const u8) *GccJit.Context {
    const cwd = std.fs.cwd();

    var bfc: bf_compiler = undefined;

    @memset(@as([*]u8, @ptrCast(&bfc))[0..@sizeOf(bf_compiler)], 0x00);

    bfc.filename = filename;
    const f_in = cwd.openFileZ(filename, .{ .mode = .read_only }) catch {
        fatal_error(&bfc, "unable to open file");
    };
    defer f_in.close();

    bfc.line = 1;

    bfc.ctxt = GccJit.Context.acquire() catch unreachable;

    bfc.ctxt.setIntOption(.optimization_level, 3);
    bfc.ctxt.setBoolOption(.dump_initial_gimple, false);
    bfc.ctxt.setBoolOption(.debuginfo, true);
    bfc.ctxt.setBoolOption(.dump_everything, false);
    bfc.ctxt.setBoolOption(.keep_intermediates, false);

    bfc.void_type = bfc.ctxt.getType(.void);
    bfc.int_type = bfc.ctxt.getType(.int);
    bfc.byte_type = bfc.ctxt.getType(.unsigned_char);
    bfc.array_type = bfc.ctxt.newArrayType(.no_location, bfc.byte_type, 30000);

    bfc.func_getchar = bfc.ctxt.newFunction(.no_location, .imported, bfc.int_type, "getchar", &.{}, .not_variadic);

    const param_c: *GccJit.Param = bfc.ctxt.newParam(.no_location, bfc.int_type, "c");
    bfc.func_putchar = bfc.ctxt.newFunction(.no_location, .imported, bfc.void_type, "putchar", @constCast(&[_]*GccJit.Param{param_c}), .not_variadic);

    bfc.func = make_main(bfc.ctxt);
    bfc.curblock = bfc.func.newBlock(.{ .name = "initial" });
    bfc.int_zero = bfc.ctxt.zero(bfc.int_type);
    bfc.int_one = bfc.ctxt.one(bfc.int_type);
    bfc.byte_zero = bfc.ctxt.zero(bfc.byte_type);
    bfc.byte_one = bfc.ctxt.one(bfc.byte_type);

    bfc.data_cells = bfc.ctxt.newGlobal(.no_location, .internal, bfc.array_type, "data_cells");
    bfc.idx = bfc.func.newLocal(.no_location, bfc.int_type, "idx");

    bfc.curblock.addComment(.no_location, "idx = 0;");
    bfc.curblock.addAssignment(.no_location, bfc.idx, bfc.int_zero);

    bfc.num_open_parens = 0;

    var read_buffer: [4096]u8 = undefined;
    var file_reader = f_in.reader(&read_buffer);

    while (true) {
        const ch = file_reader.interface.takeByte() catch break;
        bf_compile_char(&bfc, ch);
    }

    bfc.curblock.endWithReturn(.no_location, bfc.int_zero);

    return bfc.ctxt;
}

/// Entrypoint to the compiler.
pub fn main() !u8 {
    var stderr_buffer: [256]u8 = undefined;
    var stderr_writer = std.fs.File.stderr().writer(&stderr_buffer);
    const stderr = &stderr_writer.interface;
    defer stderr.flush() catch {};

    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    if (args.len != 3) {
        try stderr.print("{s}: INPUT_FILE OUTPUT_FILE\n", .{args[0]});
        return 1;
    }

    const input_file: [:0]const u8 = args[1];
    const output_file: [:0]const u8 = args[2];
    const ctxt: *GccJit.Context = bf_compile(input_file);

    ctxt.compileToFile(.executable, output_file);

    const err: ?[:0]const u8 = ctxt.getFirstError();

    if (err != null) {
        ctxt.release();
        return 1;
    }

    ctxt.release();
    return 0;
}

// Use the built compiler to compile the example to an executable:
//
//    { dg-jit-set-exe-params SRCDIR/gcc/jit/docs/examples/emit-alphabet.bf emit-alphabet.bf.exe }
//
// Then run the executable, and verify that it emits the alphabet:
//
//    { dg-final { jit-run-executable emit-alphabet.bf.exe "ABCDEFGHIJKLMNOPQRSTUVWXYZ" } }
