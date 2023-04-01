pub const c = @import("translated_gccjit.zig");
const std = @import("std");

/// Corresponds to c.gcc_jit_context
pub const JitContext = opaque {
    pub fn acquire() error{NullContext}!*JitContext {
        const c_self = c.gcc_jit_context_acquire();
        return @ptrCast(*JitContext, c_self orelse return error.NullContext);
    }

    pub fn release(self: *JitContext) void {
        const c_self = @ptrCast(*c.gcc_jit_context, self);
        c.gcc_jit_context_release(c_self);
    }
};

pub const Context = struct {
    c: *c.gcc_jit_context,

    pub fn getType(self: *const Context, jit_type: Types) Type {
        return Type{ .c = c.gcc_jit_context_get_type(self.c, @enumToInt(jit_type)) orelse unreachable };
    }

    /// jit_type should be not-void
    pub fn newParam(self: *const Context, loc: Location, jit_type: Type, name: [:0]const u8) Param {
        const c_param = switch (loc) {
            Location.location => c.gcc_jit_context_new_param(self.c, loc.location, jit_type.c, name.ptr),
            Location.no_location => c.gcc_jit_context_new_param(self.c, null, jit_type.c, name.ptr),
        };
        return Param{ .c = c_param };
    }

    const Variadic = enum(u1) {
        not_variadic = 0,
        variadic = 1,
    };

    pub fn newFunction(self: *const Context, loc: Location, kind: FunctionKind, return_type: Type, name: [:0]const u8, params: []const Param, is_variadic: Variadic) Function {
        std.debug.assert(params.len < std.math.maxInt(c_int));

        const c_params_slice = @ptrCast([]*c.gcc_jit_param, @constCast(params));
        const c_params = c_params_slice.ptr;

        const c_function = switch (loc) {
            Location.location => c.gcc_jit_context_new_function(self.c, loc.location, @enumToInt(kind), return_type.c, name.ptr, @intCast(c_int, params.len), c_params, @enumToInt(is_variadic)),
            Location.no_location => c.gcc_jit_context_new_function(self.c, null, @enumToInt(kind), return_type.c, name.ptr, @intCast(c_int, params.len), c_params, @enumToInt(is_variadic)),
        } orelse unreachable;
        return Function{ .c = c_function };
    }

    pub fn newStringLiteral(self: *const Context, value: [:0]const u8) RValue {
        return RValue{ .c = c.gcc_jit_context_new_string_literal(self.c, value.ptr) orelse unreachable };
    }

    pub fn newCall(self: *const Context, loc: Location, func: Function, args: []const RValue) RValue {
        std.debug.assert(args.len < std.math.maxInt(c_int));

        const c_args_as_slice = @ptrCast([]*c.gcc_jit_rvalue, @constCast(args));
        const c_args = c_args_as_slice.ptr;

        const c_rvalue = switch (loc) {
            Location.location => c.gcc_jit_context_new_call(self.c, if (loc == .location) loc.location else null, func.c, @intCast(c_int, args.len), c_args),
            Location.no_location => c.gcc_jit_context_new_call(self.c, if (loc == .location) loc.location else null, func.c, @intCast(c_int, args.len), c_args),
        } orelse unreachable;
        return RValue{ .c = c_rvalue };
    }

    pub fn acquire() error{NullContext}!Context {
        return Context{ .c = @ptrCast(*c.gcc_jit_context, try JitContext.acquire()) };
    }

    pub fn setBoolOption(self: *const Context, option: BoolOption, value: bool) void {
        c.gcc_jit_context_set_bool_option(self.c, @enumToInt(option), @boolToInt(value));
    }

    pub fn compile(self: *const Context) error{NullResult}!Result {
        return Result{ .c = c.gcc_jit_context_compile(self.c) orelse return error.NullResult };
    }

    pub fn release(self: *const Context) void {
        JitContext.release(@ptrCast(*JitContext, self.c));
    }

    pub fn createNewChildContext(self: *const Context) Context {
        return Context{ .c = c.gcc_jit_context_new_child_context(self.c) orelse unreachable };
    }

    pub fn newBinaryOp(self: *const Context, loc: Location, op: BinaryOp, result_type: Type, a: RValue, b: RValue) RValue {
        const c_location = switch (loc) {
            .location => loc.location,
            .no_location => null,
        };
        return RValue{ .c = c.gcc_jit_context_new_binary_op(self.c, c_location, @enumToInt(op), result_type.c, a.c, b.c) orelse unreachable };
    }

    pub fn zero(self: *const Context, numeric_type: Type) RValue {
        return RValue{ .c = c.gcc_jit_context_zero(self.c, numeric_type.c) orelse unreachable };
    }

    pub fn newComparison(self: *const Context, loc: Location, op: Comparison, a: RValue, b: RValue) RValue {
        return RValue{ .c = c.gcc_jit_context_new_comparison(self.c, if (loc == .location) loc.location else null, @enumToInt(op), a.c, b.c) orelse unreachable };
    }

    pub fn one(self: *const Context, numeric_type: Type) RValue {
        return RValue{ .c = c.gcc_jit_context_one(self.c, numeric_type.c) orelse unreachable };
    }

    pub fn compileToFile(self: *const Context, output_kind: OutputKind, output_path: [:0]const u8) void {
        c.gcc_jit_context_compile_to_file(self.c, @enumToInt(output_kind), output_path.ptr);
    }

    pub fn setIntOption(self: *const Context, opt: IntOption, value: c_int) void {
        c.gcc_jit_context_set_int_option(self.c, @enumToInt(opt), value);
    }

    pub fn newArrayType(self: *const Context, loc: Location, element_type: Type, num_elements: c_int) Type {
        return Type{ .c = c.gcc_jit_context_new_array_type(self.c, if (loc == .location) loc.location else null, element_type.c, num_elements) orelse unreachable };
    }

    pub fn newGlobal(self: *const Context, loc: Location, kind: GlobalKind, global_type: Type, name: [:0]const u8) LValue {
        return LValue{ .c = c.gcc_jit_context_new_global(self.c, if (loc == .location) loc.location else null, @enumToInt(kind), global_type.c, name.ptr) orelse unreachable };
    }

    pub fn newLocation(self: *const Context, filename: [:0]const u8, line: c_int, column: c_int) Location {
        return Location{ .location = c.gcc_jit_context_new_location(self.c, filename.ptr, line, column) orelse return .no_location };
    }

    pub fn newRvalueFromInt(self: *const Context, numeric_type: Type, value: c_int) RValue {
        return RValue{ .c = c.gcc_jit_context_new_rvalue_from_int(self.c, numeric_type.c, value) orelse unreachable };
    }

    pub fn getFirstError(self: *const Context) ?[:0]const u8 {
        return std.mem.span(c.gcc_jit_context_get_first_error(self.c));
    }

    pub fn newArrayAccess(self: *const Context, loc: Location, ptr: RValue, index: RValue) LValue {
        return LValue{ .c = c.gcc_jit_context_new_array_access(self.c, if (loc == .location) loc.location else null, ptr.c, index.c) orelse unreachable };
    }

    pub fn newCast(self: *const Context, loc: Location, rvalue: RValue, to_type: Type) RValue {
        return RValue{ .c = c.gcc_jit_context_new_cast(self.c, if (loc == .location) loc.location else null, rvalue.c, to_type.c) orelse unreachable };
    }
};

pub const GlobalKind = enum(c.enum_gcc_jit_global_kind) {
    exported = c.GCC_JIT_GLOBAL_EXPORTED,
    internal = c.GCC_JIT_GLOBAL_INTERNAL,
    imported = c.GCC_JIT_GLOBAL_IMPORTED,
};

pub const IntOption = enum(c.enum_gcc_jit_int_option) {
    optimization_level = c.GCC_JIT_INT_OPTION_OPTIMIZATION_LEVEL,
};

pub const OutputKind = enum(c.enum_gcc_jit_output_kind) {
    assembler = c.GCC_JIT_OUTPUT_KIND_ASSEMBLER,
    object_file = c.GCC_JIT_OUTPUT_KIND_OBJECT_FILE,
    dynamic_library = c.GCC_JIT_OUTPUT_KIND_DYNAMIC_LIBRARY,
    executable = c.GCC_JIT_OUTPUT_KIND_EXECUTABLE,
};

pub const Comparison = enum(c.enum_gcc_jit_comparison) {
    eq = c.GCC_JIT_COMPARISON_EQ,
    ne = c.GCC_JIT_COMPARISON_NE,
    lt = c.GCC_JIT_COMPARISON_LT,
    le = c.GCC_JIT_COMPARISON_LE,
    gt = c.GCC_JIT_COMPARISON_GT,
    ge = c.GCC_JIT_COMPARISON_GE,
};

pub const BoolOption = enum(c.enum_gcc_jit_bool_option) {
    debuginfo = c.GCC_JIT_BOOL_OPTION_DEBUGINFO,
    dump_initial_tree = c.GCC_JIT_BOOL_OPTION_DUMP_INITIAL_TREE,
    dump_initial_gimple = c.GCC_JIT_BOOL_OPTION_DUMP_INITIAL_GIMPLE,
    dump_generated_code = c.GCC_JIT_BOOL_OPTION_DUMP_GENERATED_CODE,
    dump_summary = c.GCC_JIT_BOOL_OPTION_DUMP_SUMMARY,
    dump_everything = c.GCC_JIT_BOOL_OPTION_DUMP_EVERYTHING,
    selfcheck_gc = c.GCC_JIT_BOOL_OPTION_SELFCHECK_GC,
    keep_intermediates = c.GCC_JIT_BOOL_OPTION_KEEP_INTERMEDIATES,
};

pub const Types = enum(c.enum_gcc_jit_types) {
    void = c.GCC_JIT_TYPE_VOID,
    void_ptr = c.GCC_JIT_TYPE_VOID_PTR,

    bool = c.GCC_JIT_TYPE_BOOL,

    char = c.GCC_JIT_TYPE_CHAR,
    signed_char = c.GCC_JIT_TYPE_SIGNED_CHAR,
    unsigned_char = c.GCC_JIT_TYPE_UNSIGNED_CHAR,

    short = c.GCC_JIT_TYPE_SHORT,
    unsigned_short = c.GCC_JIT_TYPE_UNSIGNED_SHORT,

    int = c.GCC_JIT_TYPE_INT,
    unsigned_int = c.GCC_JIT_TYPE_UNSIGNED_INT,

    long = c.GCC_JIT_TYPE_LONG,
    unsigned_long = c.GCC_JIT_TYPE_UNSIGNED_LONG,
    long_long = c.GCC_JIT_TYPE_LONG_LONG,
    unsigned_long_long = c.GCC_JIT_TYPE_UNSIGNED_LONG_LONG,

    float = c.GCC_JIT_TYPE_FLOAT,
    double = c.GCC_JIT_TYPE_DOUBLE,
    long_double = c.GCC_JIT_TYPE_LONG_DOUBLE,

    const_char_ptr = c.GCC_JIT_TYPE_CONST_CHAR_PTR,

    // c lib types
    size_t = c.GCC_JIT_TYPE_SIZE_T,
    file_ptr = c.GCC_JIT_TYPE_FILE_PTR,

    complex_float = c.GCC_JIT_TYPE_COMPLEX_FLOAT,
    complex_double = c.GCC_JIT_TYPE_COMPLEX_DOUBLE,
    complex_long_double = c.GCC_JIT_TYPE_COMPLEX_LONG_DOUBLE,

    uint8_t = c.GCC_JIT_TYPE_UINT8_T,
    uint16_t = c.GCC_JIT_TYPE_UINT16_T,
    uint32_t = c.GCC_JIT_TYPE_UINT32_T,
    uint64_t = c.GCC_JIT_TYPE_UINT64_T,
    uint128_t = c.GCC_JIT_TYPE_UINT128_T,

    int8_t = c.GCC_JIT_TYPE_INT8_T,
    int16_t = c.GCC_JIT_TYPE_INT16_T,
    int32_t = c.GCC_JIT_TYPE_INT32_T,
    int64_t = c.GCC_JIT_TYPE_INT64_T,
    int128_t = c.GCC_JIT_TYPE_INT128_T,
};

pub const BinaryOp = enum(c.enum_gcc_jit_binary_op) {
    plus = c.GCC_JIT_BINARY_OP_PLUS,
    minus = c.GCC_JIT_BINARY_OP_MINUS,
    mult = c.GCC_JIT_BINARY_OP_MULT,
};

pub const Object = struct {
    c: *c.gcc_jit_object,

    pub fn getDebugString(self: *const Object) []const u8 {
        const c_string = @ptrCast([*:0]const u8, c.gcc_jit_object_get_debug_string(self.c));
        return std.mem.span(c_string);
    }
};

pub const Type = struct {
    c: *c.gcc_jit_type,

    pub fn asObject(self: *const Type) Object {
        return Object{ .c = c.gcc_jit_type_as_object(self.c) orelse unreachable };
    }

    pub fn getPointer(self: *const Type) Type {
        return Type{ .c = c.gcc_jit_type_get_pointer(self.c) orelse unreachable };
    }
};

//pub const Location = struct {c: *c.gcc_jit_location};

pub const Location = union(enum) {
    location: *c.gcc_jit_location,

    no_location,
};

pub const Param = struct {
    c: *c.gcc_jit_param,

    pub fn asRvalue(self: *const Param) RValue {
        return RValue{ .c = c.gcc_jit_param_as_rvalue(self.c) orelse unreachable };
    }
};

pub const RValue = struct {
    c: *c.gcc_jit_rvalue,
};

pub const FunctionKind = enum(c.enum_gcc_jit_function_kind) {
    exported = c.GCC_JIT_FUNCTION_EXPORTED,
    internal = c.GCC_JIT_FUNCTION_INTERNAL,
    imported = c.GCC_JIT_FUNCTION_IMPORTED,
    always_inline = c.GCC_JIT_FUNCTION_ALWAYS_INLINE,
};

pub const Function = struct {
    c: *c.gcc_jit_function,

    pub fn newBlock(self: *const Function, Name: union(enum) { name: [:0]const u8, no_name }) Block {
        return Block{ .c = c.gcc_jit_function_new_block(self.c, if (Name == .name) Name.name.ptr else null) orelse unreachable };
    }

    pub fn newLocal(self: *const Function, loc: Location, local_type: Type, name: [:0]const u8) LValue {
        return LValue{ .c = c.gcc_jit_function_new_local(self.c, if (loc == .location) loc.location else null, local_type.c, name) orelse unreachable };
    }
};

pub const LValue = struct {
    c: *c.gcc_jit_lvalue,

    pub fn asRvalue(self: *const LValue) RValue {
        return RValue{ .c = c.gcc_jit_lvalue_as_rvalue(self.c) orelse unreachable };
    }
};

pub const Block = struct {
    c: *c.gcc_jit_block,

    pub fn endWithVoidReturn(self: *const Block, loc: Location) void {
        c.gcc_jit_block_end_with_void_return(self.c, if (loc == .location) loc.location else null);
    }

    pub fn addEval(self: *const Block, loc: Location, rvalue: RValue) void {
        c.gcc_jit_block_add_eval(self.c, if (loc == .location) loc.location else null, rvalue.c);
    }

    pub fn endWithReturn(self: *const Block, loc: Location, rvalue: RValue) void {
        c.gcc_jit_block_end_with_return(self.c, if (loc == .location) loc.location else null, rvalue.c);
    }

    pub fn addAssignment(self: *const Block, loc: Location, lvalue: LValue, rvalue: RValue) void {
        c.gcc_jit_block_add_assignment(self.c, if (loc == .location) loc.location else null, lvalue.c, rvalue.c);
    }

    pub fn endWithJump(self: *const Block, loc: Location, target: Block) void {
        c.gcc_jit_block_end_with_jump(self.c, if (loc == .location) loc.location else null, target.c);
    }

    pub fn endWithConditional(self: *const Block, loc: Location, boolval: RValue, on_true: Block, on_false: Block) void {
        c.gcc_jit_block_end_with_conditional(self.c, if (loc == .location) loc.location else null, boolval.c, on_true.c, on_false.c);
    }

    pub fn addAssignmentOp(self: *const Block, loc: Location, lvalue: LValue, op: BinaryOp, rvalue: RValue) void {
        c.gcc_jit_block_add_assignment_op(self.c, if (loc == .location) loc.location else null, lvalue.c, @enumToInt(op), rvalue.c);
    }

    pub fn addComment(self: *const Block, loc: Location, text: [:0]const u8) void {
        c.gcc_jit_block_add_comment(self.c, if (loc == .location) loc.location else null, text.ptr);
    }
};

pub const Result = struct {
    c: *c.gcc_jit_result,

    pub fn release(self: *const Result) void {
        c.gcc_jit_result_release(self.c);
    }

    pub fn getCode(self: *const Result, name: [:0]const u8) error{NullCode}!*anyopaque {
        return (c.gcc_jit_result_get_code(self.c, name.ptr) orelse error.NullCode);
    }
};

test "smth" {
    var ctxt_1 = try Context.acquire();
    var ctxt_2 = c.gcc_jit_context_acquire().?;
    try std.testing.expectEqual(@TypeOf(ctxt_1.c), @TypeOf(ctxt_2));
}
