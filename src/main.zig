pub const c = @cImport({
    @cInclude("libgccjit.h");
});
const std = @import("std");

pub const GccJitContext = struct {
    c: *c.gcc_jit_context,

    pub fn getType(self: *const GccJitContext, jit_type: GccJitTypes) GccJitType {
        return GccJitType{ .c = c.gcc_jit_context_get_type(self.c, @enumToInt(jit_type)) orelse unreachable };
    }

    pub fn newParam(self: *const GccJitContext, loc: ?JIT_location, jit_type: GccJitType, name: []const u8) GccJitParam {
        return GccJitParam{ .c = c.gcc_jit_context_new_param(self.c, if (loc) |l| l.c else null, jit_type.c, name.ptr) orelse unreachable };
    }

    pub fn newFunction(self: *const GccJitContext, loc: ?JIT_location, kind: FunctionKind, return_type: GccJitType, name: []const u8, params: []const GccJitParam, is_variadic: bool) GccJitFunction {
        std.debug.assert(params.len < std.math.maxInt(c_int));
        const c_params = @ptrCast([]?*c.gcc_jit_param, @constCast(params)).ptr;
        return GccJitFunction{ .c = c.gcc_jit_context_new_function(self.c, if (loc) |l| l.c else null, @enumToInt(kind), return_type.c, name.ptr, @intCast(c_int, params.len), c_params, @boolToInt(is_variadic)) orelse unreachable };
    }

    pub fn newStringLiteral(self: *const GccJitContext, value: []const u8) GccJitRValue {
        return GccJitRValue{ .c = c.gcc_jit_context_new_string_literal(self.c, value.ptr) orelse unreachable };
    }

    pub fn newCall(self: *const GccJitContext, loc: ?JIT_location, func: GccJitFunction, args: []const GccJitRValue) GccJitRValue {
        std.debug.assert(args.len < std.math.maxInt(c_int));
        const c_args = @ptrCast([]?*c.gcc_jit_rvalue, @constCast(args)).ptr;
        return GccJitRValue{ .c = c.gcc_jit_context_new_call(self.c, if (loc) |l| l.c else null, func.c, @intCast(c_int, args.len), c_args) orelse unreachable };
    }

    pub fn acquire() error{NullContext}!GccJitContext {
        return GccJitContext{ .c = c.gcc_jit_context_acquire() orelse return error.NullContext };
    }

    pub fn setBoolOption(self: *const GccJitContext, option: BoolOption, value: bool) void {
        c.gcc_jit_context_set_bool_option(self.c, @enumToInt(option), @boolToInt(value));
    }

    pub fn compile(self: *const GccJitContext) error{NullResult}!GccJitResult {
        return GccJitResult{ .c = c.gcc_jit_context_compile(self.c) orelse return error.NullResult };
    }

    pub fn release(self: *const GccJitContext) void {
        c.gcc_jit_context_release(self.c);
    }

    pub fn createNewChildContext(self: *const GccJitContext) GccJitContext {
        return GccJitContext{.c = c.gcc_jit_context_new_child_context(self.c) orelse unreachable };
    }
};

pub const BoolOption = enum(c_uint) {
    dump_generated_code = c.GCC_JIT_BOOL_OPTION_DUMP_GENERATED_CODE,
};

pub const GccJitTypes = enum(c_uint) {
    void = c.GCC_JIT_TYPE_VOID,
    const_char_ptr = c.GCC_JIT_TYPE_CONST_CHAR_PTR,
    int = c.GCC_JIT_TYPE_INT,
};

pub const GccJitObject = struct {
    c: *c.gcc_jit_object,

    pub fn getDebugString(self: *const GccJitObject) []const u8 {
        const c_string = @ptrCast([*:0]const u8, c.gcc_jit_object_get_debug_string(self.c));
	return std.mem.span(c_string);
    }
};

pub const GccJitType = struct {
    c: *c.gcc_jit_type,

    pub fn asObject(self: *const GccJitType) GccJitObject {
        return GccJitObject{.c = c.gcc_jit_type_as_object(self.c) orelse unreachable};
    }
};

pub const JIT_location = struct {
    c: *c.gcc_jit_location,
};

pub const GccJitParam = struct {
    c: *c.gcc_jit_param,

    pub fn asRvalue(self: *const GccJitParam) GccJitRValue {
        return GccJitRValue{ .c = c.gcc_jit_param_as_rvalue(self.c) orelse unreachable };
    }
};

pub const GccJitRValue = struct {
    c: *c.gcc_jit_rvalue,
};

pub const FunctionKind = enum(c_uint) {
    exported = c.GCC_JIT_FUNCTION_EXPORTED,
    imported = c.GCC_JIT_FUNCTION_IMPORTED,
};

pub const GccJitFunction = struct {
    c: *c.gcc_jit_function,

    pub fn newBlock(self: *const GccJitFunction, name: ?[]const u8) JIT_block {
        return JIT_block{ .c = c.gcc_jit_function_new_block(self.c, if (name) |n| n.ptr else null) orelse unreachable };
    }
};

pub const JIT_block = struct {
    c: *c.gcc_jit_block,

    pub fn endWithVoidReturn(self: *const JIT_block, loc: ?JIT_location) void {
        c.gcc_jit_block_end_with_void_return(self.c, if (loc) |l| l.c else null);
    }

    pub fn addEval(self: *const JIT_block, loc: ?JIT_location, rvalue: GccJitRValue) void {
        c.gcc_jit_block_add_eval(self.c, if (loc) |l| l.c else null, rvalue.c);
    }
};

pub const GccJitResult = struct {
    c: *c.gcc_jit_result,

    pub fn release(self: *const GccJitResult) void {
        c.gcc_jit_result_release(self.c);
    }

    pub fn getCode(self: *const GccJitResult, name: []const u8) error{NullCode}!?*anyopaque {
        return c.gcc_jit_result_get_code(self.c, name.ptr) orelse return error.NullCode;
    }
};

// Tutorial part 1: Hello World
pub fn create_code(ctxt: GccJitContext) void {
    const void_type: GccJitType = ctxt.getType(.void);
    const const_char_ptr_type: GccJitType = ctxt.getType(.const_char_ptr);
    const param_name: GccJitParam = ctxt.newParam(null, const_char_ptr_type, "name");
    const func: GccJitFunction = ctxt.newFunction(null, .exported, void_type, "greet", &.{param_name}, false);

    const param_format: GccJitParam = ctxt.newParam(null, const_char_ptr_type, "format");
    const printf_func: GccJitFunction = ctxt.newFunction(null, .imported, ctxt.getType(.int), "printf", &.{param_format}, true);
    var args: [2]GccJitRValue = undefined;
    args[0] = ctxt.newStringLiteral("hello %s\n");
    args[1] = param_name.asRvalue();

    const block: JIT_block = func.newBlock(null);

    block.addEval(null, ctxt.newCall(null, printf_func, &args));
    block.endWithVoidReturn(null);
}
pub fn main() void {
    var ctxt: GccJitContext = undefined;
    var result: GccJitResult = undefined;

    ctxt = GccJitContext.acquire() catch {
        std.log.err("NULL ctxt", .{});
        std.os.exit(@as(c_int, 1));
    };

    ctxt.setBoolOption(.dump_generated_code, false);

    create_code(ctxt);

    result = ctxt.compile() catch {
        std.log.err("NULL result", .{});
        std.os.exit(@as(c_int, 1));
    };

    const fn_type = *const fn ([*c]const u8) callconv(.C) void;
    const greet: fn_type = @ptrCast(fn_type, result.getCode("greet") catch {
        std.log.err("NULL greet", .{});
        std.os.exit(@as(c_int, 1));
    });

    greet("world");
    // fflush(stdout)

    ctxt.release();
    result.release();
}

test "tutorial 2" {
    var ctxt = try GccJitContext.acquire();
    const int_type = ctxt.getType(.int);

    //ctxt.release();
    const obj = int_type.asObject();
    std.debug.print("obj: {s}", .{obj.getDebugString()});
}
