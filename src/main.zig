pub const c = @import("translated_gccjit.zig");
const std = @import("std");

pub const JitContext = opaque {
    //extern fn gcc_jit_context_acquire() ?*JitContext;
    pub fn acquire() error{NullContext}!*JitContext {
        return @ptrCast(*JitContext, c.gcc_jit_context_acquire() orelse return error.NullContext);
    }
};

pub const Context = struct {
    c: *c.gcc_jit_context,

    pub fn getType(self: *const Context, jit_type: Types) Type {
        return Type{ .c = c.gcc_jit_context_get_type(self.c, @enumToInt(jit_type)) orelse unreachable };
    }

    pub fn newParam(self: *const Context, loc: Location, jit_type: Type, name: [:0]const u8) Param {
        //return Param{ .c = c.gcc_jit_context_new_param(self.c, if (loc == .location) loc.location else null, jit_type.c, name.ptr) orelse unreachable };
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
        //return Context{ .c = @ptrCast(?*c.gcc_jit_context, JitContext.gcc_jit_context_acquire()) orelse return error.NullContext };
        //return Context{ .c = c.gcc_jit_context_acquire() orelse return error.NullContext };
    }

    pub fn setBoolOption(self: *const Context, option: BoolOption, value: bool) void {
        c.gcc_jit_context_set_bool_option(self.c, @enumToInt(option), @boolToInt(value));
    }

    pub fn compile(self: *const Context) error{NullResult}!Result {
        return Result{ .c = c.gcc_jit_context_compile(self.c) orelse return error.NullResult };
    }

    pub fn release(self: *const Context) void {
        c.gcc_jit_context_release(self.c);
    }

    pub fn createNewChildContext(self: *const Context) Context {
        return Context{ .c = c.gcc_jit_context_new_child_context(self.c) orelse unreachable };
    }
};

pub const BoolOption = enum(c_uint) {
    dump_generated_code = c.GCC_JIT_BOOL_OPTION_DUMP_GENERATED_CODE,
};

pub const Types = enum(c_uint) {
    void = c.GCC_JIT_TYPE_VOID,
    const_char_ptr = c.GCC_JIT_TYPE_CONST_CHAR_PTR,
    int = c.GCC_JIT_TYPE_INT,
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

pub const FunctionKind = enum(c_uint) {
    exported = c.GCC_JIT_FUNCTION_EXPORTED,
    imported = c.GCC_JIT_FUNCTION_IMPORTED,
};

pub const Function = struct {
    c: *c.gcc_jit_function,

    pub fn newBlock(self: *const Function, name: ?[:0]const u8) Block {
        return Block{ .c = c.gcc_jit_function_new_block(self.c, if (name) |n| n.ptr else null) orelse unreachable };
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
};

pub const Result = struct {
    c: *c.gcc_jit_result,

    pub fn release(self: *const Result) void {
        c.gcc_jit_result_release(self.c);
    }

    pub fn getCode(self: *const Result, name: [:0]const u8) error{NullCode}!?*anyopaque {
        return c.gcc_jit_result_get_code(self.c, name.ptr) orelse return error.NullCode;
    }
};

test "smth" {
    var ctxt_1 = try Context.acquire();
    var ctxt_2 = c.gcc_jit_context_acquire().?;
    try std.testing.expectEqual(@TypeOf(ctxt_1.c), @TypeOf(ctxt_2));
}
