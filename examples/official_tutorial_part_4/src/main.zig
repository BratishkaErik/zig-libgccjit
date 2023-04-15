// Tutorial part 4: Adding JIT-compilation to a toy interpreter

// This is port of C file with example from official documentation
// https://gcc.gnu.org/onlinedocs/gcc-12.2.0/jit/intro/tutorial04.html#putting-it-all-together

// Original description of file:
//
//    A simple stack-based virtual machine to demonstrate
//    JIT-compilation.
//    Copyright (C) 2014-2023 Free Software Foundation, Inc.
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

// Special note: because of huge amount of code,
// this example differs much more from original than others

const std = @import("std");

pub const LIBGCCJIT_ABI_VERSION = 0;
const GccJit = @import("zig-libgccjit");

// Functions are compiled to this function ptr type.
const toyvm_compiled_code = *const fn (c_int) callconv(.C) c_int;

const opcode = enum {
    // Ops taking no operand.
    DUP,
    ROT,
    BINARY_ADD,
    BINARY_SUBTRACT,
    BINARY_MULT,
    BINARY_COMPARE_LT,
    RECURSE,
    RETURN,

    // Ops taking an operand.
    PUSH_CONST,
    JUMP_ABS_IF_TRUE,
};

pub const FIRST_UNARY_OPCODE = opcode.PUSH_CONST;

const opcode_names = [_][]const u8{
    "DUP",
    "ROT",
    "BINARY_ADD",
    "BINARY_SUBTRACT",
    "BINARY_MULT",
    "BINARY_COMPARE_LT",
    "RECURSE",
    "RETURN",

    "PUSH_CONST",
    "JUMP_ABS_IF_TRUE",
};

const toyvm_op = struct {
    // Which operation.
    op_opcode: opcode,

    // Some opcodes take an argument.
    op_operand: c_int,

    // The line number of the operation within the source file.
    op_linenum: c_int,
};

pub const MAX_OPS = 64;

const toyvm_function = struct {
    fn_filename: [:0]const u8,
    fn_num_ops: c_int,
    fn_ops: [MAX_OPS]toyvm_op,
};

pub const MAX_STACK_DEPTH = 8;

const toyvm_frame = struct {
    frm_function: *toyvm_function,
    frm_pc: c_int,
    frm_stack: [MAX_STACK_DEPTH]c_int,
    frm_cur_depth: c_int,
};

fn add_op(@"fn": *toyvm_function, _opcode: opcode, operand: c_int, linenum: c_int) void {
    var op: *toyvm_op = undefined;
    std.debug.assert(@"fn".fn_num_ops < MAX_OPS);
    op = &@"fn".fn_ops[@intCast(usize, @"fn".fn_num_ops)];
    @"fn".fn_num_ops += 1;
    op.op_opcode = _opcode;
    op.op_operand = operand;
    op.op_linenum = linenum;
}

fn add_unary_op(@"fn": *toyvm_function, _opcode: opcode, rest_of_line: []const u8, linenum: c_int) void {
    const rest_of_line_without_space = std.mem.trim(u8, rest_of_line, " ");
    var operand = std.fmt.parseInt(c_int, rest_of_line_without_space, 10) catch unreachable;
    add_op(@"fn", _opcode, operand, linenum);
}

fn get_function_name(allocator: std.mem.Allocator, _filename: []const u8) ![:0]const u8 {
    var filename: []const u8 = undefined;

    // Skip any path separators.
    const pathsep: ?usize = std.mem.lastIndexOf(u8, _filename, "/");
    if (pathsep) |_pathsep| {
        filename = _filename[_pathsep + 1 ..];
    } else {
        filename = _filename;
    }

    // Copy filename to funcname.
    var funcname: [:0]u8 = try allocator.allocSentinel(u8, filename.len, '\x00');

    std.mem.copy(u8, funcname, filename);

    // Convert "." to NIL terminator.
    std.mem.replaceScalar(u8, funcname, '.', '\x00');

    return funcname;
}

/// caller will own returned @"fn"
fn toyvm_function_parse(allocator: std.mem.Allocator, filename: [:0]const u8, name: []const u8) !*toyvm_function {
    const stdout = std.io.getStdOut().writer();
    const stderr = std.io.getStdErr().writer();
    const cwd = std.fs.cwd();

    var linenum: c_int = 0;
    _ = name;

    const f = try cwd.openFileZ(filename, .{ .mode = .read_only });
    defer f.close();

    var @"fn": *toyvm_function = try allocator.create(toyvm_function);

    @"fn".fn_num_ops = 0;
    @"fn".fn_filename = filename;

    // Read the lines of the file.
    while (try f.reader().readUntilDelimiterOrEofAlloc(allocator, '\n', 100_000)) |line| {
        // Note that this is a terrible parser, but it avoids the need to
        // bring in lex/yacc as a dependency.
        linenum += 1;

        if (true) {
            try stdout.print("{d:3}: {s}\n", .{ linenum, line });
        }

        if (line.len == 0)
            continue;

        // Lines beginning with # are comments.
        if (line[0] == '#')
            continue;

        // Skip blank lines.
        // (note: already skipped by readUntilDelimiterOrEofAlloc
        if (line[0] == '\n')
            continue;

        // #define LINE_MATCHES(OPCODE) (0 == strncmp ((OPCODE), line, strlen (OPCODE)))

        // zig-note: I will simply use std.mem.startsWith(u8, line, opcode);
        // todo: find a way to use variable of struct in inner struct, currently it is compile error
        const comparator = struct {
            _line: []const u8,

            pub fn MATCHES(self: @This(), _opcode: []const u8) bool {
                return std.mem.startsWith(u8, self._line, _opcode);
            }
        };
        const LINE = comparator{ ._line = line };
        // zig-note end

        // if (LINE_MATCHES("DUP\n")) but see note above
        if (LINE.MATCHES("DUP"))
            add_op(@"fn", .DUP, 0, linenum)
        else if (LINE.MATCHES("ROT"))
            add_op(@"fn", .ROT, 0, linenum)
        else if (LINE.MATCHES("BINARY_ADD"))
            add_op(@"fn", .BINARY_ADD, 0, linenum)
        else if (LINE.MATCHES("BINARY_SUBTRACT"))
            add_op(@"fn", .BINARY_SUBTRACT, 0, linenum)
        else if (LINE.MATCHES("BINARY_MULT"))
            add_op(@"fn", .BINARY_MULT, 0, linenum)
        else if (LINE.MATCHES("BINARY_COMPARE_LT"))
            add_op(@"fn", .BINARY_COMPARE_LT, 0, linenum)
        else if (LINE.MATCHES("RECURSE"))
            add_op(@"fn", .RECURSE, 0, linenum)
        else if (LINE.MATCHES("RETURN"))
            add_op(@"fn", .RETURN, 0, linenum)
        else if (LINE.MATCHES("PUSH_CONST "))
            add_unary_op(@"fn", .PUSH_CONST, line["PUSH_CONST ".len..], linenum)
        else if (LINE.MATCHES("JUMP_ABS_IF_TRUE "))
            add_unary_op(@"fn", .JUMP_ABS_IF_TRUE, line["JUMP_ABS_IF_TRUE ".len..], linenum)
        else {
            try stderr.print("{s}:{d}: parse error\n", .{ filename, linenum });
            return error.ParseError;
        }
    } else {}

    return @"fn";
}

fn toyvm_function_disassemble_op(@"fn": *toyvm_function, op: *toyvm_op, index: usize, out: anytype) !void {
    try out.print("{s}:{d}: index {d}: {s}", .{ @"fn".fn_filename, op.op_linenum, index, opcode_names[@enumToInt(op.op_opcode)] });
    if (@enumToInt(op.op_opcode) >= @enumToInt(FIRST_UNARY_OPCODE))
        try out.print(" {d}", .{op.op_operand});
    try out.writeAll("\n");
}

fn toyvm_function_disassemble(@"fn": *toyvm_function, out: anytype) !void {
    for (0..@intCast(usize, @"fn".fn_num_ops)) |i| {
        var op: *toyvm_op = &@"fn".fn_ops[i];
        try toyvm_function_disassemble_op(@"fn", op, i, out);
    }
}

fn toyvm_frame_push(frame: *toyvm_frame, arg: c_int) void {
    std.debug.assert(frame.frm_cur_depth < MAX_STACK_DEPTH);
    frame.frm_stack[@intCast(usize, frame.frm_cur_depth)] = arg;
    frame.frm_cur_depth += 1;
}

fn toyvm_frame_pop(frame: *toyvm_frame) c_int {
    std.debug.assert(frame.frm_cur_depth > 0);
    frame.frm_cur_depth -= 1;
    return frame.frm_stack[@intCast(usize, frame.frm_cur_depth)];
}

fn toyvm_frame_dump_stack(frame: *toyvm_frame, out: anytype) !void {
    try out.writeAll("stack:");
    for (0..@intCast(usize, frame.frm_cur_depth)) |i| {
       try out.print(" {d}", .{frame.frm_stack[i]});
     }
   try out.writeAll("\n");
}

// Execute the given function.
fn toyvm_function_interpret(@"fn": *toyvm_function, arg: c_int, trace: anytype) c_int {
    var frame: toyvm_frame = undefined;

    // #define PUSH(ARG) (toyvm_frame_push (&frame, (ARG)))
    // #define POP(ARG) (toyvm_frame_pop (&frame))
    // zig-note: same
    const popper_pusher = struct {
        _frame: *toyvm_frame,

        pub fn USH(self: @This(), _arg: c_int) void {
            toyvm_frame_push(self._frame, _arg);
        }

        pub fn OP(self: @This()) c_int {
            return toyvm_frame_pop(self._frame);
        }
    };
    const P = popper_pusher{ ._frame = &frame };

    frame.frm_function = @"fn";
    frame.frm_pc = 0;
    frame.frm_cur_depth = 0;

    //PUSH (arg);
    P.USH(arg);

    while (true) {
        var op: *toyvm_op = undefined;
        var x: c_int = undefined;
        var y: c_int = undefined;
        std.debug.assert(frame.frm_pc < @"fn".fn_num_ops);
        op = &@"fn".fn_ops[@intCast(usize, frame.frm_pc)];
        frame.frm_pc += 1;

        if (@hasDecl(@TypeOf(trace), "writeAll")) {
            toyvm_frame_dump_stack(&frame, trace) catch {};
            toyvm_function_disassemble_op(@"fn", op, @intCast(usize, frame.frm_pc), trace) catch {};
        }

        switch (op.op_opcode) {
            // Ops taking no operand.
            .DUP => {
                x = P.OP();
                P.USH(x);
                P.USH(x);
            },

            .ROT => {
                y = P.OP();
                x = P.OP();
                P.USH(y);
                P.USH(x);
            },

            .BINARY_ADD => {
                y = P.OP();
                x = P.OP();
                P.USH(x + y);
            },

            .BINARY_SUBTRACT => {
                y = P.OP();
                x = P.OP();
                P.USH(x - y);
            },

            .BINARY_MULT => {
                y = P.OP();
                x = P.OP();
                P.USH(x * y);
            },

            .BINARY_COMPARE_LT => {
                y = P.OP();
                x = P.OP();
                P.USH(@boolToInt(x < y));
            },

            .RECURSE => {
                x = P.OP();
                x = toyvm_function_interpret(@"fn", x, trace);
                P.USH(x);
            },

            .RETURN => {
                return P.OP();
            },

            // Ops taking an operand.
            .PUSH_CONST => {
                P.USH(op.op_operand);
            },

            .JUMP_ABS_IF_TRUE => {
                x = P.OP();
                if (x == 1)
                    frame.frm_pc = op.op_operand;
            },

            // else => unreachable, // unknown opcode
        } // end of switch on opcode
    } // end of while loop

    // #undef PUSH
    // #undef POP
    return 0;
}

// JIT compilation.

const compilation_state = struct {
    ctxt: *GccJit.Context,

    int_type: *GccJit.Type,
    bool_type: *GccJit.Type,
    stack_type: *GccJit.Type, // int[MAX_STACK_DEPTH]

    const_one: *GccJit.Rvalue,

    @"fn": *GccJit.Function,
    param_arg: *GccJit.Param,
    stack: *GccJit.Lvalue,
    stack_depth: *GccJit.Lvalue,
    x: *GccJit.Lvalue,
    y: *GccJit.Lvalue,

    op_locs: [MAX_OPS]GccJit.Location,
    initial_block: *GccJit.Block,
    op_blocks: [MAX_OPS]*GccJit.Block,
};

// Stack manipulation.

fn add_push(
    state: *compilation_state,
    block: *GccJit.Block,
    rvalue: *GccJit.Rvalue,
    loc: GccJit.Location,
) void {
    // stack[stack_depth] = RVALUE
    block.addAssignment(
        loc,
        // stack[stack_depth]
        state.ctxt.newArrayAccess(loc, state.stack.asRvalue(), state.stack_depth.asRvalue()),
        rvalue,
    );

    // "stack_depth++;".
    block.addAssignmentOp(loc, state.stack_depth, .plus, state.const_one);
}

fn add_pop(
    state: *compilation_state,
    block: *GccJit.Block,
    lvalue: *GccJit.Lvalue,
    loc: GccJit.Location,
) void {
    // "--stack_depth;".
    block.addAssignmentOp(loc, state.stack_depth, .minus, state.const_one);

    // "LVALUE = stack[stack_depth];".
    block.addAssignment(
        loc,
        lvalue,
        // stack[stack_depth]
        state.ctxt.newArrayAccess(loc, state.stack.asRvalue(), state.stack_depth.asRvalue()).asRvalue(),
    );
}

// A struct to hold the compilation results.

const toyvm_compiled_function = struct {
    cf_jit_result: *GccJit.Result,
    cf_code: toyvm_compiled_code,
};

// The main compilation hook.

fn toyvm_function_compile(allocator: std.mem.Allocator, @"fn": *toyvm_function) !*toyvm_compiled_function {
    var state: compilation_state = undefined;

    @memset(@ptrCast([*]u8, &state), 0, @sizeOf(compilation_state));

    const funcname: [:0]const u8 = try get_function_name(allocator, @"fn".fn_filename);

    state.ctxt = GccJit.Context.acquire() catch unreachable;

    state.ctxt.setBoolOption(.dump_initial_gimple, false);
    state.ctxt.setBoolOption(.dump_generated_code, false);
    state.ctxt.setIntOption(.optimization_level, 3);
    state.ctxt.setBoolOption(.keep_intermediates, false);
    state.ctxt.setBoolOption(.dump_everything, false);
    state.ctxt.setBoolOption(.debuginfo, true);

    // Create types.
    state.int_type = state.ctxt.getType(.int);
    state.bool_type = state.ctxt.getType(.bool);
    state.stack_type = state.ctxt.newArrayType(.no_location, state.int_type, MAX_STACK_DEPTH);

    // The constant value 1.
    state.const_one = state.ctxt.one(state.int_type);

    // Create locations.
    for (0..@intCast(usize, @"fn".fn_num_ops)) |pc| {
        var op: *toyvm_op = &@"fn".fn_ops[pc];

        state.op_locs[pc] = state.ctxt.newLocation(@"fn".fn_filename, op.op_linenum, 0); // column
    }

    // Creating the function.
    state.param_arg = state.ctxt.newParam(state.op_locs[0], state.int_type, "arg");
    state.@"fn" = state.ctxt.newFunction(state.op_locs[0], .exported, state.int_type, funcname, &[_]*GccJit.Param{state.param_arg}, .not_variadic);

    // Create stack lvalues.
    state.stack = state.@"fn".newLocal(.no_location, state.stack_type, "stack");
    state.stack_depth = state.@"fn".newLocal(.no_location, state.int_type, "stack_depth");
    state.x = state.@"fn".newLocal(.no_location, state.int_type, "x");
    state.y = state.@"fn".newLocal(.no_location, state.int_type, "y");

    // 1st pass: create blocks, one per opcode.

    // We need an entry block to do one-time initialization, so create that
    // first.
    state.initial_block = state.@"fn".newBlock(.{ .name = "initial" });

    // Create a block per operation.
    for (0..@intCast(usize, @"fn".fn_num_ops)) |pc| {
        var buf: [100:0]u8 = undefined;
        _ = try std.fmt.bufPrintZ(&buf, "instr{d}", .{pc});
        state.op_blocks[pc] = state.@"fn".newBlock(.{ .name = &buf });
    }

    // Populate the initial block.

    // "stack_depth = 0;".
    state.initial_block.addAssignment(state.op_locs[0], state.stack_depth, state.ctxt.zero(state.int_type));

    // "PUSH (arg);".
    add_push(&state, state.initial_block, state.param_arg.asRvalue(), state.op_locs[0]);

    // ...and jump to insn 0.
    state.initial_block.endWithJump(state.op_locs[0], state.op_blocks[0]);

    // 2nd pass: fill in instructions.
    for (0..@intCast(usize, @"fn".fn_num_ops)) |pc| {
        const loc: GccJit.Location = state.op_locs[pc];

        const block: *GccJit.Block = state.op_blocks[pc];
        const next_block: ?*GccJit.Block = if (pc < @"fn".fn_num_ops)
            state.op_blocks[pc + 1]
        else
            null;

        var op: *toyvm_op = &@"fn".fn_ops[pc];

        // Helper macros.

        // #define X_EQUALS_POP()\
        //       add_pop (&state, block, state.x, loc)
        // #define Y_EQUALS_POP()\
        //       add_pop (&state, block, state.y, loc)
        // #define PUSH_RVALUE(RVALUE)\
        //       add_push (&state, block, (RVALUE), loc)
        // #define PUSH_X()\
        //       PUSH_RVALUE (gcc_jit_lvalue_as_rvalue (state.x))
        // #define PUSH_Y() \
        //       PUSH_RVALUE (gcc_jit_lvalue_as_rvalue (state.y))
        const X_EQUALS = struct {
            state: *compilation_state,
            block: *GccJit.Block,
            loc: GccJit.Location,

            pub fn POP(self: @This()) void {
                add_pop(self.state, self.block, self.state.x, self.loc);
            }
        }{ .state = &state, .block = block, .loc = loc };
        const Y_EQUALS = struct {
            state: *compilation_state,
            block: *GccJit.Block,
            loc: GccJit.Location,

            pub fn POP(self: @This()) void {
                add_pop(self.state, self.block, self.state.y, self.loc);
            }
        }{ .state = &state, .block = block, .loc = loc };
        const PUSH = struct {
            state: *compilation_state,
            block: *GccJit.Block,
            loc: GccJit.Location,

            pub fn RVALUE(self: @This(), rvalue: *GccJit.Rvalue) void {
                add_push(self.state, self.block, rvalue, self.loc);
            }

            pub fn X(self: @This()) void {
                self.RVALUE(self.state.x.asRvalue());
            }

            pub fn Y(self: @This()) void {
                self.RVALUE(self.state.y.asRvalue());
            }
        }{ .state = &state, .block = block, .loc = loc };

        block.addComment(loc, @tagName(op.op_opcode));

        // Handle the individual opcodes.

        switch (op.op_opcode) {
            .DUP => {
                X_EQUALS.POP();
                PUSH.X();
                PUSH.X();
            },

            .ROT => {
                Y_EQUALS.POP();
                X_EQUALS.POP();
                PUSH.Y();
                PUSH.X();
            },

            .BINARY_ADD => {
                Y_EQUALS.POP();
                X_EQUALS.POP();
                PUSH.RVALUE(
                    state.ctxt.newBinaryOp(
                        loc,
                        .plus,
                        state.int_type,
                        state.x.asRvalue(),
                        state.y.asRvalue(),
                    ),
                );
            },

            .BINARY_SUBTRACT => {
                Y_EQUALS.POP();
                X_EQUALS.POP();
                PUSH.RVALUE(
                    state.ctxt.newBinaryOp(
                        loc,
                        .minus,
                        state.int_type,
                        state.x.asRvalue(),
                        state.y.asRvalue(),
                    ),
                );
            },

            .BINARY_MULT => {
                Y_EQUALS.POP();
                X_EQUALS.POP();
                PUSH.RVALUE(
                    state.ctxt.newBinaryOp(
                        loc,
                        .mult,
                        state.int_type,
                        state.x.asRvalue(),
                        state.y.asRvalue(),
                    ),
                );
            },

            .BINARY_COMPARE_LT => {
                Y_EQUALS.POP();
                X_EQUALS.POP();
                PUSH.RVALUE(
                    // cast of bool to int
                    state.ctxt.newCast(
                        loc,
                        // (x < y) as a bool
                        state.ctxt.newComparison(
                            loc,
                            .less_than,
                            state.x.asRvalue(),
                            state.y.asRvalue(),
                        ),
                        state.int_type,
                    ),
                );
            },

            .RECURSE => {
                X_EQUALS.POP();
                const arg: *GccJit.Rvalue = state.x.asRvalue();
                PUSH.RVALUE(
                    state.ctxt.newCall(
                        loc,
                        state.@"fn",
                        &[_]*GccJit.Rvalue{arg},
                    ),
                );
            },

            .RETURN => {
                X_EQUALS.POP();
                block.endWithReturn(loc, state.x.asRvalue());
            },

            // Ops taking an operand.
            .PUSH_CONST => {
                PUSH.RVALUE(
                    state.ctxt.newRvalueFromInt(
                        state.int_type,
                        op.op_operand,
                    ),
                );
            },

            .JUMP_ABS_IF_TRUE => {
                X_EQUALS.POP();
                block.endWithConditional(
                    loc,
                    // "(bool)x".
                    state.ctxt.newCast(loc, state.x.asRvalue(), state.bool_type),
                    // on_true
                    state.op_blocks[@intCast(usize, op.op_operand)],
                    // on_false
                    next_block.?,
                );
            },

            // else => unreachable,
        } // end of switch on opcode

        // Go to the next block.
        if (op.op_opcode != .JUMP_ABS_IF_TRUE and op.op_opcode != .RETURN) {
            block.endWithJump(
                loc,
                next_block.?,
            );
        }
    } // end of loop on PC locations.

    // We've now finished populating the context.  Compile it.
    const jit_result: *GccJit.Result = state.ctxt.compile() catch unreachable;
    state.ctxt.release();

    var toyvm_result: *toyvm_compiled_function = try allocator.create(toyvm_compiled_function);

    toyvm_result.cf_jit_result = jit_result;
    toyvm_result.cf_code = @ptrCast(
        toyvm_compiled_code,
        jit_result.getCode(funcname) catch unreachable,
    );
    // (this leaks "jit_result" and "funcname")
    return toyvm_result;
}

pub fn main() !u8 {
    const stdout = std.io.getStdOut().writer();
    const stderr = std.io.getStdErr().writer();

    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();
    //defer _ = gpa.deinit();

    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    if (args.len != 3) {
        try stdout.print("{s} FILENAME INPUT: Parse and run a .toy file\n", .{args[0]});
        return 1;
    }

    const filename: [:0]const u8 = args[1];

    var @"fn": *toyvm_function = try toyvm_function_parse(allocator, filename, filename);
    defer allocator.destroy(@"fn");

    if (true) {
        try toyvm_function_disassemble(@"fn", stdout);
    }

    try stdout.print("interpreter result: {d}\n", .{toyvm_function_interpret(@"fn", try std.fmt.parseInt(c_int, args[2], 10), if (false) stderr else .{})});

    // JIT-compilation.
    var compiled_fn: *toyvm_compiled_function = try toyvm_function_compile(allocator, @"fn");
    defer allocator.destroy(compiled_fn);

    const code: toyvm_compiled_code = compiled_fn.cf_code;
    const input_for_code = try std.fmt.parseInt(c_int, args[2], 10);

    try stdout.print("compiler result: {d}\n", .{code(input_for_code)});
    
    compiled_fn.cf_jit_result.release();

    return 0;
}

// doesn't work now
test "factorial.toy" {
    if (true) return error.SkipZigTest;

    const test_script = struct {
        fn test_script(allocator: std.mem.Allocator, comptime scripts_dir: []const u8, comptime script_name: [:0]const u8, input: c_int, expected_result: c_int) !void {
            const script_path = (scripts_dir ++ script_name);

            var @"fn": *toyvm_function = try toyvm_function_parse(allocator, script_path, script_name);
            defer allocator.destroy(@"fn");

            const interpreted_result: c_int = toyvm_function_interpret(@"fn", input, null);
            try std.testing.expectEqual(expected_result, interpreted_result);

            const compiled_fn: *const toyvm_compiled_function = try toyvm_function_compile(allocator, @"fn");
            const code: toyvm_compiled_code = compiled_fn.cf_code;
            defer GccJit.Result.release(compiled_fn.cf_jit_result);
            
            const compiled_result: c_int = code(input);
            try std.testing.expectEqual(expected_result, compiled_result);
        }
    }.test_script;

    const allocator = std.testing.allocator;

    const factorial_toy_path = "factorial.toy";
    const input = 10;
    const expected_result: c_int = 3628800;
    
    try test_script(allocator, "examples/", factorial_toy_path, input, expected_result);
}

test "fibonacci.toy" {
    if (true) return error.SkipZigTest;
    const expected_result: c_int = 55;
    _ = expected_result;
}
