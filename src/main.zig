pub const c = @import("translated_gccjit.zig");
const std = @import("std");

pub const Context = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const c_type = c.gcc_jit_context;

    pub inline fn toC(self: *Context) *c_type {
        return @ptrCast(*c_type, self);
    }

    pub inline fn fromC(c_struct: *c_type) *Context {
        return @ptrCast(*Context, c_struct);
    }

    // Functions itself
    // 1
    pub fn acquire() error{NullContext}!*Context {
        const c_self = c.gcc_jit_context_acquire();
        return fromC(c_self orelse return error.NullContext);
    }
    pub fn release(self: *Context) void {
        c.gcc_jit_context_release(self.toC());
    }

    // 2
    pub fn setStringOption(self: *Context, option: StringOption, value: ?[:0]const u8) void {
        c.gcc_jit_context_set_str_option(self.toC(), @enumToInt(option), if (value) |val| val.ptr else null);
    }
    pub fn setIntOption(self: *Context, option: IntOption, value: c_int) void {
        c.gcc_jit_context_set_int_option(self.toC(), @enumToInt(option), value);
    }
    pub fn setBoolOption(self: *Context, option: BoolOption, value: bool) void {
        c.gcc_jit_context_set_bool_option(self.toC(), @enumToInt(option), @boolToInt(value));
    }

    // 3
    pub fn compile(self: *Context) error{NullResult}!*Result {
        return Result.fromC(c.gcc_jit_context_compile(self.toC()) orelse return error.NullResult);
    }

    // 4
    pub fn compileToFile(self: *Context, output_kind: OutputKind, output_path: [:0]const u8) void {
        c.gcc_jit_context_compile_to_file(self.toC(), @enumToInt(output_kind), output_path.ptr);
    }
    // dumpToFile

    // 5
    // setLogfile
    pub fn getFirstError(self: *Context) ?[:0]const u8 {
        return std.mem.span(c.gcc_jit_context_get_first_error(self.toC()));
    }
    // getLastError

    // 6
    pub fn newLocation(self: *Context, filename: [:0]const u8, line: c_int, column: c_int) Location {
        return Location{ .location = c.gcc_jit_context_new_location(self.toC(), filename.ptr, line, column) orelse return .no_location };
    }

    // 7
    pub fn getType(self: *Context, jit_type: Types) *Type {
        return Type.fromC(c.gcc_jit_context_get_type(self.toC(), @enumToInt(jit_type)) orelse unreachable);
    }
    // getIntType

    // 8
    pub fn newArrayType(self: *Context, loc: Location, element_type: *Type, num_elements: c_int) *Type {
        return Type.fromC(c.gcc_jit_context_new_array_type(self.toC(), loc.toC(), element_type.toC(), num_elements) orelse unreachable);
    }
    // newField

    // 9
    // newStructType
    // newOpaqueStruct

    // 10
    // newUnionType
    // newFunctionPtrType
    pub fn newParam(self: *Context, loc: Location, param_type: *Type, name: [:0]const u8) *Param {
        //param_type not void
        return Param.fromC(c.gcc_jit_context_new_param(self.toC(), loc.toC(), param_type.toC(), name.ptr) orelse unreachable);
    }

    // 11
    const Variadic = enum(u1) {
        not_variadic = 0,
        variadic = 1,
    };
    pub fn newFunction(self: *Context, loc: Location, kind: FunctionKind, return_type: *Type, name: [:0]const u8, params: []*Param, is_variadic: Variadic) *Function {
        std.debug.assert(params.len < std.math.maxInt(c_int));

        const c_params_slice = @ptrCast([]*Param.c_type, params);
        const c_params = c_params_slice.ptr;

        return Function.fromC(c.gcc_jit_context_new_function(self.toC(), loc.toC(), @enumToInt(kind), return_type.toC(), name.ptr, @intCast(c_int, params.len), c_params, @enumToInt(is_variadic)) orelse unreachable);
    }
    // getBuiltinFunction

    // 12
    pub fn newGlobal(self: *Context, loc: Location, kind: GlobalKind, global_type: *Type, name: [:0]const u8) *Lvalue {
        return Lvalue.fromC(c.gcc_jit_context_new_global(self.toC(), loc.toC(), @enumToInt(kind), global_type.toC(), name.ptr) orelse unreachable);
    }

    // 13
    pub fn newRvalueFromInt(self: *Context, numeric_type: *Type, value: c_int) *Rvalue {
        return Rvalue.fromC(c.gcc_jit_context_new_rvalue_from_int(self.toC(), numeric_type.toC(), value) orelse unreachable);
    }
    // newRvalueFromLong
    pub fn zero(self: *Context, numeric_type: *Type) *Rvalue {
        return Rvalue.fromC(c.gcc_jit_context_zero(self.toC(), numeric_type.toC()) orelse unreachable);
    }
    pub fn one(self: *Context, numeric_type: *Type) *Rvalue {
        return Rvalue.fromC(c.gcc_jit_context_one(self.toC(), numeric_type.toC()) orelse unreachable);
    }
    // newRvalueFromDouble
    // newRvalueFromPtr
    // null
    pub fn newStringLiteral(self: *Context, value: [:0]const u8) *Rvalue {
        return Rvalue.fromC(c.gcc_jit_context_new_string_literal(self.toC(), value.ptr) orelse unreachable);
    }

    // 14
    // newUnaryOp

    // 15
    pub fn newBinaryOp(self: *Context, loc: Location, op: BinaryOp, result_type: *Type, a: *Rvalue, b: *Rvalue) *Rvalue {
        return Rvalue.fromC(c.gcc_jit_context_new_binary_op(self.toC(), loc.toC(), @enumToInt(op), result_type.toC(), a.toC(), b.toC()) orelse unreachable);
    }

    // 16
    pub fn newComparison(self: *Context, loc: Location, op: Comparison, a: *Rvalue, b: *Rvalue) *Rvalue {
        return Rvalue.fromC(c.gcc_jit_context_new_comparison(self.toC(), loc.toC(), @enumToInt(op), a.toC(), b.toC()) orelse unreachable);
    }
    pub fn newCall(self: *Context, loc: Location, func: *Function, args: []*Rvalue) *Rvalue {
        std.debug.assert(args.len < std.math.maxInt(c_int));

        const c_args_as_slice = @ptrCast([]*Rvalue.c_type, args);
        const c_args = c_args_as_slice.ptr;

        return Rvalue.fromC(c.gcc_jit_context_new_call(self.toC(), loc.toC(), func.toC(), @intCast(c_int, args.len), c_args) orelse unreachable);
    }
    // newCallThroughPtr
    pub fn newCast(self: *Context, loc: Location, rvalue: *Rvalue, to_type: *Type) *Rvalue {
        return Rvalue.fromC(c.gcc_jit_context_new_cast(self.toC(), loc.toC(), rvalue.toC(), to_type.toC()) orelse unreachable);
    }

    // 17
    pub fn newArrayAccess(self: *Context, loc: Location, ptr: *Rvalue, index: *Rvalue) *Lvalue {
        return Lvalue.fromC(c.gcc_jit_context_new_array_access(self.toC(), loc.toC(), ptr.toC(), index.toC()) orelse unreachable);
    }

    // 18
    // newChildContext
    // dumpReproducerToFile
    // enableDump
};

pub const Result = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const c_type = c.gcc_jit_result;

    pub inline fn toC(self: *Result) *c_type {
        return @ptrCast(*c_type, self);
    }

    pub inline fn fromC(c_struct: *c_type) *Result {
        return @ptrCast(*Result, c_struct);
    }

    // Functions itself
    // 1
    pub fn getCode(self: *Result, funcname: [:0]const u8) error{NullFunction}!*anyopaque {
        return c.gcc_jit_result_get_code(self.toC(), funcname.ptr) orelse return error.NullFunction;
    }
    pub fn getGlobal(self: *Result, name: [:0]const u8) error{NullGlobal}!*anyopaque {
        return c.gcc_jit_result_get_global(self.toC(), name.ptr) orelse return error.NullGlobal;
    }
    pub fn release(self: *Result) void {
        c.gcc_jit_result_release(self.toC());
    }
};

pub const Object = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const c_type = c.gcc_jit_object;

    pub inline fn toC(self: *Object) *c_type {
        return @ptrCast(*c_type, self);
    }

    pub inline fn fromC(c_struct: *c_type) *Object {
        return @ptrCast(*Object, c_struct);
    }

    // Functions itself
    // 1
    // getContext
    // getDebugString
};

pub const Location = union(enum) {
    location: *c_type,
    no_location: void,

    // Helpers to translate from and to corresponding C struct
    pub const c_type = c.gcc_jit_location;

    pub inline fn toC(self: Location) ?*c_type {
        return switch (self) {
            .location => |loc| loc,
            .no_location => null,
        };
    }

    // Functions itself
    // 1
    // asObject
};

pub const Type = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const c_type = c.gcc_jit_type;

    pub inline fn toC(self: *Type) *c_type {
        return @ptrCast(*c_type, self);
    }

    pub inline fn fromC(c_struct: *c_type) *Type {
        return @ptrCast(*Type, c_struct);
    }

    // Functions itself
    // 1
    // asObject

    // 2
    pub fn getPointer(self: *Type) *Type {
        return Type.fromC(c.gcc_jit_type_get_pointer(self.toC()) orelse unreachable);
    }
    // getConst
    // getVolatile
};

pub const Struct = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const c_type = c.gcc_jit_struct;

    pub inline fn toC(self: *Struct) *c_type {
        return @ptrCast(*c_type, self);
    }

    pub inline fn fromC(c_struct: *c_type) *Struct {
        return @ptrCast(*Struct, c_struct);
    }

    // Functions itself
    // 1
    // asType
    // setFields
};

pub const Field = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const c_type = c.gcc_jit_field;

    pub inline fn toC(self: *Field) *c_type {
        return @ptrCast(*c_type, self);
    }

    pub inline fn fromC(c_struct: *c_type) *Field {
        return @ptrCast(*Field, c_struct);
    }

    // Functions itself
    // 1
    // asObject
};

pub const Function = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const c_type = c.gcc_jit_function;

    pub inline fn toC(self: *Function) *c_type {
        return @ptrCast(*c_type, self);
    }

    pub inline fn fromC(c_struct: *c_type) *Function {
        return @ptrCast(*Function, c_struct);
    }

    // Functions itself
    // 1
    // asObject
    // getParam
    // dumpToDot

    // 2
    pub fn newBlock(self: *Function, Name: union(enum) { name: [:0]const u8, no_name }) *Block {
        return Block.fromC(c.gcc_jit_function_new_block(self.toC(), if (Name == .name) Name.name.ptr else null) orelse unreachable);
    }

    // 3
    pub fn newLocal(self: *Function, loc: Location, local_type: *Type, name: [:0]const u8) *Lvalue {
        return Lvalue.fromC(c.gcc_jit_function_new_local(self.toC(), loc.toC(), local_type.toC(), name.ptr) orelse unreachable);
    }
};

pub const Block = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const c_type = c.gcc_jit_block;

    pub inline fn toC(self: *Block) *c_type {
        return @ptrCast(*c_type, self);
    }

    pub inline fn fromC(c_struct: *c_type) *Block {
        return @ptrCast(*Block, c_struct);
    }

    // Functions itself
    // 1
    // asObject
    // getFunction

    // 2
    pub fn addEval(self: *Block, loc: Location, rvalue: *Rvalue) void {
        c.gcc_jit_block_add_eval(self.toC(), loc.toC(), rvalue.toC());
    }
    pub fn addAssignment(self: *Block, loc: Location, lvalue: *Lvalue, rvalue: *Rvalue) void {
        c.gcc_jit_block_add_assignment(self.toC(), loc.toC(), lvalue.toC(), rvalue.toC());
    }
    pub fn addAssignmentOp(self: *Block, loc: Location, lvalue: *Lvalue, op: BinaryOp, rvalue: *Rvalue) void {
        c.gcc_jit_block_add_assignment_op(self.toC(), loc.toC(), lvalue.toC(), @enumToInt(op), rvalue.toC());
    }
    pub fn addComment(self: *Block, loc: Location, text: [:0]const u8) void {
        c.gcc_jit_block_add_comment(self.toC(), loc.toC(), text.ptr);
    }
    pub fn endWithConditional(self: *Block, loc: Location, boolval: *Rvalue, on_true: *Block, on_false: *Block) void {
        c.gcc_jit_block_end_with_conditional(self.toC(), loc.toC(), boolval.toC(), on_true.toC(), on_false.toC());
    }
    pub fn endWithJump(self: *Block, loc: Location, target: *Block) void {
        c.gcc_jit_block_end_with_jump(self.toC(), loc.toC(), target.toC());
    }
    pub fn endWithReturn(self: *Block, loc: Location, rvalue: *Rvalue) void {
        c.gcc_jit_block_end_with_return(self.toC(), loc.toC(), rvalue.toC());
    }
    pub fn endWithVoidReturn(self: *Block, loc: Location) void {
        c.gcc_jit_block_end_with_void_return(self.toC(), loc.toC());
    }
};

pub const Rvalue = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const c_type = c.gcc_jit_rvalue;

    pub inline fn toC(self: *Rvalue) *c_type {
        return @ptrCast(*c_type, self);
    }

    pub inline fn fromC(c_struct: *c_type) *Rvalue {
        return @ptrCast(*Rvalue, c_struct);
    }

    // Functions itself
    // 1
    // asObject
    // getType

    // 2
    // accessField
    // dereferenceField
    // dereference
};

pub const Lvalue = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const c_type = c.gcc_jit_lvalue;

    pub inline fn toC(self: *Lvalue) *c_type {
        return @ptrCast(*c_type, self);
    }

    pub inline fn fromC(c_struct: *c_type) *Lvalue {
        return @ptrCast(*Lvalue, c_struct);
    }

    // Functions itself
    // 1
    // asObject
    pub fn asRvalue(self: *Lvalue) *Rvalue {
        return Rvalue.fromC(c.gcc_jit_lvalue_as_rvalue(self.toC()) orelse unreachable);
    }

    // 2
    // accessField

    // 3
    // getAddress
};

pub const Param = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const c_type = c.gcc_jit_param;

    pub inline fn toC(self: *Param) *c_type {
        return @ptrCast(*c_type, self);
    }

    pub inline fn fromC(c_struct: *c_type) *Param {
        return @ptrCast(*Param, c_struct);
    }

    // Functions itself
    // 1
    // asObject
    // asLvalue
    pub fn asRvalue(self: *Param) *Rvalue {
        return Rvalue.fromC(c.gcc_jit_param_as_rvalue(self.toC()) orelse unreachable);
    }
};

// Now enums!
pub const StringOption = enum(c.enum_gcc_jit_str_option) {
    program_name = c.GCC_JIT_STR_OPTION_PROGNAME,
};
pub const IntOption = enum(c.enum_gcc_jit_int_option) {
    optimization_level = c.GCC_JIT_INT_OPTION_OPTIMIZATION_LEVEL,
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

pub const OutputKind = enum(c.enum_gcc_jit_output_kind) {
    assembler = c.GCC_JIT_OUTPUT_KIND_ASSEMBLER,
    object_file = c.GCC_JIT_OUTPUT_KIND_OBJECT_FILE,
    dynamic_library = c.GCC_JIT_OUTPUT_KIND_DYNAMIC_LIBRARY,
    executable = c.GCC_JIT_OUTPUT_KIND_EXECUTABLE,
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

    //uint8_t = c.GCC_JIT_TYPE_UINT8_T,
    //uint16_t = c.GCC_JIT_TYPE_UINT16_T,
    //uint32_t = c.GCC_JIT_TYPE_UINT32_T,
    //uint64_t = c.GCC_JIT_TYPE_UINT64_T,
    //uint128_t = c.GCC_JIT_TYPE_UINT128_T,

    //int8_t = c.GCC_JIT_TYPE_INT8_T,
    //int16_t = c.GCC_JIT_TYPE_INT16_T,
    //int32_t = c.GCC_JIT_TYPE_INT32_T,
    //int64_t = c.GCC_JIT_TYPE_INT64_T,
    //int128_t = c.GCC_JIT_TYPE_INT128_T,
};

pub const FunctionKind = enum(c.enum_gcc_jit_function_kind) {
    exported = c.GCC_JIT_FUNCTION_EXPORTED,
    internal = c.GCC_JIT_FUNCTION_INTERNAL,
    imported = c.GCC_JIT_FUNCTION_IMPORTED,
    always_inline = c.GCC_JIT_FUNCTION_ALWAYS_INLINE,
};

pub const TlsModel = enum(c.enum_gcc_jit_tls_model) {
    none = c.GCC_JIT_TLS_MODEL_NONE,
    global_dynamic = c.GCC_JIT_TLS_MODEL_GLOBAL_DYNAMIC,
    local_dynamic = c.GCC_JIT_TLS_MODEL_LOCAL_DYNAMIC,
    initial_exec = c.GCC_JIT_TLS_MODEL_INITIAL_EXEC,
    local_exec = c.GCC_JIT_TLS_MODEL_LOCAL_EXEC,
};

pub const GlobalKind = enum(c.enum_gcc_jit_global_kind) {
    exported = c.GCC_JIT_GLOBAL_EXPORTED,
    internal = c.GCC_JIT_GLOBAL_INTERNAL,
    imported = c.GCC_JIT_GLOBAL_IMPORTED,
};

pub const UnaryUp = enum(c.enum_gcc_jit_unary_op) {
    minus = c.GCC_JIT_UNARY_OP_MINUS,
    bitwise_negate = c.GCC_JIT_UNARY_OP_BITWISE_NEGATE,
    logical_negate = c.GCC_JIT_UNARY_OP_LOGICAL_NEGATE,
    abs = c.GCC_JIT_UNARY_OP_ABS,
};

pub const BinaryOp = enum(c.enum_gcc_jit_binary_op) {
    plus = c.GCC_JIT_BINARY_OP_PLUS,
    minus = c.GCC_JIT_BINARY_OP_MINUS,
    mult = c.GCC_JIT_BINARY_OP_MULT,
    divide = c.GCC_JIT_BINARY_OP_DIVIDE,
    modulo = c.GCC_JIT_BINARY_OP_MODULO,

    bitwise_and = c.GCC_JIT_BINARY_OP_BITWISE_AND,
    bitwise_xor = c.GCC_JIT_BINARY_OP_BITWISE_XOR,
    bitwise_or = c.GCC_JIT_BINARY_OP_BITWISE_OR,

    logical_and = c.GCC_JIT_BINARY_OP_LOGICAL_AND,
    logical_or = c.GCC_JIT_BINARY_OP_LOGICAL_OR,

    left_shift = c.GCC_JIT_BINARY_OP_LSHIFT,
    right_shift = c.GCC_JIT_BINARY_OP_RSHIFT,
};

pub const Comparison = enum(c.enum_gcc_jit_comparison) {
    equals = c.GCC_JIT_COMPARISON_EQ,
    not_equals = c.GCC_JIT_COMPARISON_NE,
    less_than = c.GCC_JIT_COMPARISON_LT,
    less_than_or_equals = c.GCC_JIT_COMPARISON_LE,
    greater_than = c.GCC_JIT_COMPARISON_GT,
    greater_than_or_equals = c.GCC_JIT_COMPARISON_GE,
};
