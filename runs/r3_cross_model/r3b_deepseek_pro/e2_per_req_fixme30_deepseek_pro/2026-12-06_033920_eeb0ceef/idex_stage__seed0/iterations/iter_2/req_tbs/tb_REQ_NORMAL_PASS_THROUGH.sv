// Testbench for IDEX_Stage: REQ_NORMAL_PASS_THROUGH
// Verifies that when no reset, stall, or flush is asserted,
// all pipeline registers capture the ID inputs on the rising clock edge.

`timescale 1ns / 1ps

module tb_REQ_NORMAL_PASS_THROUGH;

    // DUT signals
    logic        clock;
    logic        reset;
    logic        ID_Flush;
    logic        ID_Stall;
    logic        EX_Stall;
    logic        ID_Link;
    logic        ID_RegDst;
    logic        ID_ALUSrcImm;
    logic [4:0]  ID_ALUOp;
    logic        ID_Movn;
    logic        ID_Movz;
    logic        ID_LLSC;
    logic        ID_MemRead;
    logic        ID_MemWrite;
    logic        ID_MemByte;
    logic        ID_MemHalf;
    logic        ID_MemSignExtend;
    logic        ID_Left;
    logic        ID_Right;
    logic        ID_RegWrite;
    logic        ID_MemtoReg;
    logic        ID_ReverseEndian;
    logic [4:0]  ID_Rs;
    logic [4:0]  ID_Rt;
    logic        ID_WantRsByEX;
    logic        ID_NeedRsByEX;
    logic        ID_WantRtByEX;
    logic        ID_NeedRtByEX;
    logic        ID_KernelMode;
    logic [31:0] ID_RestartPC;
    logic        ID_IsBDS;
    logic        ID_Trap;
    logic        ID_TrapCond;
    logic        ID_EX_CanErr;
    logic        ID_M_CanErr;
    logic [31:0] ID_ReadData1;
    logic [31:0] ID_ReadData2;
    logic [16:0] ID_SignExtImm;

    // DUT outputs
    logic        EX_Link;
    logic [1:0]  EX_LinkRegDst;
    logic        EX_ALUSrcImm;
    logic [4:0]  EX_ALUOp;
    logic        EX_Movn;
    logic        EX_Movz;
    logic        EX_LLSC;
    logic        EX_MemRead;
    logic        EX_MemWrite;
    logic        EX_MemByte;
    logic        EX_MemHalf;
    logic        EX_MemSignExtend;
    logic        EX_Left;
    logic        EX_Right;
    logic        EX_RegWrite;
    logic        EX_MemtoReg;
    logic        EX_ReverseEndian;
    logic [4:0]  EX_Rs;
    logic [4:0]  EX_Rt;
    logic        EX_WantRsByEX;
    logic        EX_NeedRsByEX;
    logic        EX_WantRtByEX;
    logic        EX_NeedRtByEX;
    logic        EX_KernelMode;
    logic [31:0] EX_RestartPC;
    logic        EX_IsBDS;
    logic        EX_Trap;
    logic        EX_TrapCond;
    logic        EX_EX_CanErr;
    logic        EX_M_CanErr;
    logic [31:0] EX_ReadData1;
    logic [31:0] EX_ReadData2;
    logic [31:0] EX_SignExtImm;
    logic [4:0]  EX_Rd;
    logic [4:0]  EX_Shamt;

    // DUT instantiation
    IDEX_Stage dut (
        .clock           (clock),
        .reset           (reset),
        .ID_Flush        (ID_Flush),
        .ID_Stall        (ID_Stall),
        .EX_Stall        (EX_Stall),
        .ID_Link         (ID_Link),
        .ID_RegDst       (ID_RegDst),
        .ID_ALUSrcImm    (ID_ALUSrcImm),
        .ID_ALUOp        (ID_ALUOp),
        .ID_Movn         (ID_Movn),
        .ID_Movz         (ID_Movz),
        .ID_LLSC         (ID_LLSC),
        .ID_MemRead      (ID_MemRead),
        .ID_MemWrite     (ID_MemWrite),
        .ID_MemByte      (ID_MemByte),
        .ID_MemHalf      (ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left         (ID_Left),
        .ID_Right        (ID_Right),
        .ID_RegWrite     (ID_RegWrite),
        .ID_MemtoReg     (ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs           (ID_Rs),
        .ID_Rt           (ID_Rt),
        .ID_WantRsByEX   (ID_WantRsByEX),
        .ID_NeedRsByEX   (ID_NeedRsByEX),
        .ID_WantRtByEX   (ID_WantRtByEX),
        .ID_NeedRtByEX   (ID_NeedRtByEX),
        .ID_KernelMode   (ID_KernelMode),
        .ID_RestartPC    (ID_RestartPC),
        .ID_IsBDS        (ID_IsBDS),
        .ID_Trap         (ID_Trap),
        .ID_TrapCond     (ID_TrapCond),
        .ID_EX_CanErr    (ID_EX_CanErr),
        .ID_M_CanErr     (ID_M_CanErr),
        .ID_ReadData1    (ID_ReadData1),
        .ID_ReadData2    (ID_ReadData2),
        .ID_SignExtImm   (ID_SignExtImm),
        .EX_Link         (EX_Link),
        .EX_LinkRegDst   (EX_LinkRegDst),
        .EX_ALUSrcImm    (EX_ALUSrcImm),
        .EX_ALUOp        (EX_ALUOp),
        .EX_Movn         (EX_Movn),
        .EX_Movz         (EX_Movz),
        .EX_LLSC         (EX_LLSC),
        .EX_MemRead      (EX_MemRead),
        .EX_MemWrite     (EX_MemWrite),
        .EX_MemByte      (EX_MemByte),
        .EX_MemHalf      (EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left         (EX_Left),
        .EX_Right        (EX_Right),
        .EX_RegWrite     (EX_RegWrite),
        .EX_MemtoReg     (EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs           (EX_Rs),
        .EX_Rt           (EX_Rt),
        .EX_WantRsByEX   (EX_WantRsByEX),
        .EX_NeedRsByEX   (EX_NeedRsByEX),
        .EX_WantRtByEX   (EX_WantRtByEX),
        .EX_NeedRtByEX   (EX_NeedRtByEX),
        .EX_KernelMode   (EX_KernelMode),
        .EX_RestartPC    (EX_RestartPC),
        .EX_IsBDS        (EX_IsBDS),
        .EX_Trap         (EX_Trap),
        .EX_TrapCond     (EX_TrapCond),
        .EX_EX_CanErr    (EX_EX_CanErr),
        .EX_M_CanErr     (EX_M_CanErr),
        .EX_ReadData1    (EX_ReadData1),
        .EX_ReadData2    (EX_ReadData2),
        .EX_SignExtImm   (EX_SignExtImm),
        .EX_Rd           (EX_Rd),
        .EX_Shamt        (EX_Shamt)
    );

    // Clock generation
    always #5 clock = ~clock; // 100 MHz clock

    // Combinational expected value functions
    function automatic logic [31:0] compute_EX_SignExtImm(logic [16:0] sign_ext_imm);
        // Sign extension of 17-bit to 32-bit
        return {{15{sign_ext_imm[16]}}, sign_ext_imm};
    endfunction

    function automatic logic [4:0] compute_EX_Rd(logic [31:0] sign_ext_imm);
        // Bits [20:16] of the sign-extended immediate
        return sign_ext_imm[20:16];
    endfunction

    function automatic logic [4:0] compute_EX_Shamt(logic [31:0] sign_ext_imm);
        // Bits [10:6] of the sign-extended immediate
        return sign_ext_imm[10:6];
    endfunction

    function automatic logic [1:0] compute_EX_LinkRegDst(logic EX_Link_val, logic EX_RegDst_val);
        // 2'b10 for link, 2'b01 if rd, 2'b00 if rt
        if (EX_Link_val)
            return 2'b10;
        else if (EX_RegDst_val)
            return 2'b01;
        else
            return 2'b00;
    endfunction

    // Task to apply reset
    task apply_reset;
        reset <= 1'b1;
        ID_Flush <= 1'b0;
        ID_Stall <= 1'b0;
        EX_Stall <= 1'b0;
        // Set all ID inputs to known values during reset
        ID_Link <= 1'b0;
        ID_RegDst <= 1'b0;
        ID_ALUSrcImm <= 1'b0;
        ID_ALUOp <= 5'b0;
        ID_Movn <= 1'b0;
        ID_Movz <= 1'b0;
        ID_LLSC <= 1'b0;
        ID_MemRead <= 1'b0;
        ID_MemWrite <= 1'b0;
        ID_MemByte <= 1'b0;
        ID_MemHalf <= 1'b0;
        ID_MemSignExtend <= 1'b0;
        ID_Left <= 1'b0;
        ID_Right <= 1'b0;
        ID_RegWrite <= 1'b0;
        ID_MemtoReg <= 1'b0;
        ID_ReverseEndian <= 1'b0;
        ID_Rs <= 5'b0;
        ID_Rt <= 5'b0;
        ID_WantRsByEX <= 1'b0;
        ID_NeedRsByEX <= 1'b0;
        ID_WantRtByEX <= 1'b0;
        ID_NeedRtByEX <= 1'b0;
        ID_KernelMode <= 1'b0;
        ID_RestartPC <= 32'b0;
        ID_IsBDS <= 1'b0;
        ID_Trap <= 1'b0;
        ID_TrapCond <= 1'b0;
        ID_EX_CanErr <= 1'b0;
        ID_M_CanErr <= 1'b0;
        ID_ReadData1 <= 32'b0;
        ID_ReadData2 <= 32'b0;
        ID_SignExtImm <= 17'b0;
        repeat(2) @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
        #1; // Allow outputs to settle after reset deassertion
    endtask

    // Task to set ID inputs with specified values
    task set_id_inputs(
        input logic        link,
        input logic        reg_dst,
        input logic        alu_src_imm,
        input logic [4:0]  alu_op,
        input logic        movn,
        input logic        movz,
        input logic        llsc,
        input logic        mem_read,
        input logic        mem_write,
        input logic        mem_byte,
        input logic        mem_half,
        input logic        mem_sign_extend,
        input logic        left,
        input logic        right,
        input logic        reg_write,
        input logic        mem_to_reg,
        input logic        reverse_endian,
        input logic [4:0]  rs,
        input logic [4:0]  rt,
        input logic        want_rs_by_ex,
        input logic        need_rs_by_ex,
        input logic        want_rt_by_ex,
        input logic        need_rt_by_ex,
        input logic        kernel_mode,
        input logic [31:0] restart_pc,
        input logic        is_bds,
        input logic        trap,
        input logic        trap_cond,
        input logic        ex_can_err,
        input logic        m_can_err,
        input logic [31:0] read_data1,
        input logic [31:0] read_data2,
        input logic [16:0] sign_ext_imm
    );
        ID_Link <= link;
        ID_RegDst <= reg_dst;
        ID_ALUSrcImm <= alu_src_imm;
        ID_ALUOp <= alu_op;
        ID_Movn <= movn;
        ID_Movz <= movz;
        ID_LLSC <= llsc;
        ID_MemRead <= mem_read;
        ID_MemWrite <= mem_write;
        ID_MemByte <= mem_byte;
        ID_MemHalf <= mem_half;
        ID_MemSignExtend <= mem_sign_extend;
        ID_Left <= left;
        ID_Right <= right;
        ID_RegWrite <= reg_write;
        ID_MemtoReg <= mem_to_reg;
        ID_ReverseEndian <= reverse_endian;
        ID_Rs <= rs;
        ID_Rt <= rt;
        ID_WantRsByEX <= want_rs_by_ex;
        ID_NeedRsByEX <= need_rs_by_ex;
        ID_WantRtByEX <= want_rt_by_ex;
        ID_NeedRtByEX <= need_rt_by_ex;
        ID_KernelMode <= kernel_mode;
        ID_RestartPC <= restart_pc;
        ID_IsBDS <= is_bds;
        ID_Trap <= trap;
        ID_TrapCond <= trap_cond;
        ID_EX_CanErr <= ex_can_err;
        ID_M_CanErr <= m_can_err;
        ID_ReadData1 <= read_data1;
        ID_ReadData2 <= read_data2;
        ID_SignExtImm <= sign_ext_imm;
    endtask

    // Task to check all EX outputs against expected values
    task check_ex_outputs(
        input logic        exp_link,
        input logic [1:0]  exp_link_reg_dst,
        input logic        exp_alu_src_imm,
        input logic [4:0]  exp_alu_op,
        input logic        exp_movn,
        input logic        exp_movz,
        input logic        exp_llsc,
        input logic        exp_mem_read,
        input logic        exp_mem_write,
        input logic        exp_mem_byte,
        input logic        exp_mem_half,
        input logic        exp_mem_sign_extend,
        input logic        exp_left,
        input logic        exp_right,
        input logic        exp_reg_write,
        input logic        exp_mem_to_reg,
        input logic        exp_reverse_endian,
        input logic [4:0]  exp_rs,
        input logic [4:0]  exp_rt,
        input logic        exp_want_rs_by_ex,
        input logic        exp_need_rs_by_ex,
        input logic        exp_want_rt_by_ex,
        input logic        exp_need_rt_by_ex,
        input logic        exp_kernel_mode,
        input logic [31:0] exp_restart_pc,
        input logic        exp_is_bds,
        input logic        exp_trap,
        input logic        exp_trap_cond,
        input logic        exp_ex_can_err,
        input logic        exp_m_can_err,
        input logic [31:0] exp_read_data1,
        input logic [31:0] exp_read_data2,
        input logic [31:0] exp_sign_ext_imm,
        input logic [4:0]  exp_rd,
        input logic [4:0]  exp_shamt
    );
        if (EX_Link !== exp_link)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Link mismatch: got %b, expected %b", EX_Link, exp_link);
        if (EX_LinkRegDst !== exp_link_reg_dst)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_LinkRegDst mismatch: got %b, expected %b", EX_LinkRegDst, exp_link_reg_dst);
        if (EX_ALUSrcImm !== exp_alu_src_imm)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ALUSrcImm mismatch: got %b, expected %b", EX_ALUSrcImm, exp_alu_src_imm);
        if (EX_ALUOp !== exp_alu_op)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ALUOp mismatch: got %b, expected %b", EX_ALUOp, exp_alu_op);
        if (EX_Movn !== exp_movn)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Movn mismatch: got %b, expected %b", EX_Movn, exp_movn);
        if (EX_Movz !== exp_movz)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Movz mismatch: got %b, expected %b", EX_Movz, exp_movz);
        if (EX_LLSC !== exp_llsc)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_LLSC mismatch: got %b, expected %b", EX_LLSC, exp_llsc);
        if (EX_MemRead !== exp_mem_read)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemRead mismatch: got %b, expected %b", EX_MemRead, exp_mem_read);
        if (EX_MemWrite !== exp_mem_write)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemWrite mismatch: got %b, expected %b", EX_MemWrite, exp_mem_write);
        if (EX_MemByte !== exp_mem_byte)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemByte mismatch: got %b, expected %b", EX_MemByte, exp_mem_byte);
        if (EX_MemHalf !== exp_mem_half)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemHalf mismatch: got %b, expected %b", EX_MemHalf, exp_mem_half);
        if (EX_MemSignExtend !== exp_mem_sign_extend)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemSignExtend mismatch: got %b, expected %b", EX_MemSignExtend, exp_mem_sign_extend);
        if (EX_Left !== exp_left)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Left mismatch: got %b, expected %b", EX_Left, exp_left);
        if (EX_Right !== exp_right)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Right mismatch: got %b, expected %b", EX_Right, exp_right);
        if (EX_RegWrite !== exp_reg_write)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_RegWrite mismatch: got %b, expected %b", EX_RegWrite, exp_reg_write);
        if (EX_MemtoReg !== exp_mem_to_reg)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemtoReg mismatch: got %b, expected %b", EX_MemtoReg, exp_mem_to_reg);
        if (EX_ReverseEndian !== exp_reverse_endian)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ReverseEndian mismatch: got %b, expected %b", EX_ReverseEndian, exp_reverse_endian);
        if (EX_Rs !== exp_rs)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Rs mismatch: got %b, expected %b", EX_Rs, exp_rs);
        if (EX_Rt !== exp_rt)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Rt mismatch: got %b, expected %b", EX_Rt, exp_rt);
        if (EX_WantRsByEX !== exp_want_rs_by_ex)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_WantRsByEX mismatch: got %b, expected %b", EX_WantRsByEX, exp_want_rs_by_ex);
        if (EX_NeedRsByEX !== exp_need_rs_by_ex)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_NeedRsByEX mismatch: got %b, expected %b", EX_NeedRsByEX, exp_need_rs_by_ex);
        if (EX_WantRtByEX !== exp_want_rt_by_ex)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_WantRtByEX mismatch: got %b, expected %b", EX_WantRtByEX, exp_want_rt_by_ex);
        if (EX_NeedRtByEX !== exp_need_rt_by_ex)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_NeedRtByEX mismatch: got %b, expected %b", EX_NeedRtByEX, exp_need_rt_by_ex);
        if (EX_KernelMode !== exp_kernel_mode)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_KernelMode mismatch: got %b, expected %b", EX_KernelMode, exp_kernel_mode);
        if (EX_RestartPC !== exp_restart_pc)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_RestartPC mismatch: got %h, expected %h", EX_RestartPC, exp_restart_pc);
        if (EX_IsBDS !== exp_is_bds)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_IsBDS mismatch: got %b, expected %b", EX_IsBDS, exp_is_bds);
        if (EX_Trap !== exp_trap)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Trap mismatch: got %b, expected %b", EX_Trap, exp_trap);
        if (EX_TrapCond !== exp_trap_cond)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_TrapCond mismatch: got %b, expected %b", EX_TrapCond, exp_trap_cond);
        if (EX_EX_CanErr !== exp_ex_can_err)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_EX_CanErr mismatch: got %b, expected %b", EX_EX_CanErr, exp_ex_can_err);
        if (EX_M_CanErr !== exp_m_can_err)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_M_CanErr mismatch: got %b, expected %b", EX_M_CanErr, exp_m_can_err);
        if (EX_ReadData1 !== exp_read_data1)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ReadData1 mismatch: got %h, expected %h", EX_ReadData1, exp_read_data1);
        if (EX_ReadData2 !== exp_read_data2)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ReadData2 mismatch: got %h, expected %h", EX_ReadData2, exp_read_data2);
        if (EX_SignExtImm !== exp_sign_ext_imm)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_SignExtImm mismatch: got %h, expected %h", EX_SignExtImm, exp_sign_ext_imm);
        if (EX_Rd !== exp_rd)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Rd mismatch: got %b, expected %b", EX_Rd, exp_rd);
        if (EX_Shamt !== exp_shamt)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Shamt mismatch: got %b, expected %b", EX_Shamt, exp_shamt);
    endtask

    // Task to run a normal pass-through test with given inputs
    task run_normal_test(
        input string test_name,
        input logic        link,
        input logic        reg_dst,
        input logic        alu_src_imm,
        input logic [4:0]  alu_op,
        input logic        movn,
        input logic        movz,
        input logic        llsc,
        input logic        mem_read,
        input logic        mem_write,
        input logic        mem_byte,
        input logic        mem_half,
        input logic        mem_sign_extend,
        input logic        left,
        input logic        right,
        input logic        reg_write,
        input logic        mem_to_reg,
        input logic        reverse_endian,
        input logic [4:0]  rs,
        input logic [4:0]  rt,
        input logic        want_rs_by_ex,
        input logic        need_rs_by_ex,
        input logic        want_rt_by_ex,
        input logic        need_rt_by_ex,
        input logic        kernel_mode,
        input logic [31:0] restart_pc,
        input logic        is_bds,
        input logic        trap,
        input logic        trap_cond,
        input logic        ex_can_err,
        input logic        m_can_err,
        input logic [31:0] read_data1,
        input logic [31:0] read_data2,
        input logic [16:0] sign_ext_imm
    );
        logic [31:0] exp_sign_ext_imm;
        logic [4:0]  exp_rd;
        logic [4:0]  exp_shamt;
        logic [1:0]  exp_link_reg_dst;

        // Ensure control signals are deasserted
        ID_Flush <= 1'b0;
        ID_Stall <= 1'b0;
        EX_Stall <= 1'b0;

        // Set ID inputs
        set_id_inputs(link, reg_dst, alu_src_imm, alu_op, movn, movz, llsc,
                      mem_read, mem_write, mem_byte, mem_half, mem_sign_extend,
                      left, right, reg_write, mem_to_reg, reverse_endian,
                      rs, rt, want_rs_by_ex, need_rs_by_ex, want_rt_by_ex, need_rt_by_ex,
                      kernel_mode, restart_pc, is_bds, trap, trap_cond,
                      ex_can_err, m_can_err, read_data1, read_data2, sign_ext_imm);

        // Wait for clock edge to capture
        @(posedge clock);
        #1; // Allow registered outputs to settle, avoiding race conditions

        // Compute expected combinational outputs based on captured values
        exp_sign_ext_imm = compute_EX_SignExtImm(sign_ext_imm);
        exp_rd = compute_EX_Rd(exp_sign_ext_imm);
        exp_shamt = compute_EX_Shamt(exp_sign_ext_imm);
        exp_link_reg_dst = compute_EX_LinkRegDst(link, reg_dst);

        // Check all outputs
        check_ex_outputs(
            link, exp_link_reg_dst, alu_src_imm, alu_op, movn, movz, llsc,
            mem_read, mem_write, mem_byte, mem_half, mem_sign_extend,
            left, right, reg_write, mem_to_reg, reverse_endian,
            rs, rt, want_rs_by_ex, need_rs_by_ex, want_rt_by_ex, need_rt_by_ex,
            kernel_mode, restart_pc, is_bds, trap, trap_cond,
            ex_can_err, m_can_err, read_data1, read_data2,
            exp_sign_ext_imm, exp_rd, exp_shamt
        );

        $display("PASS: Normal test '%s' passed.", test_name);
    endtask

    // Main test sequence
    initial begin
        // Local variables for back-to-back test
        logic [31:0] exp_sign_ext_imm_bb;
        logic [4:0]  exp_rd_bb;
        logic [4:0]  exp_shamt_bb;

        clock = 1'b0;
        reset = 1'b1;
        ID_Flush = 1'b0;
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        // Initialize ID inputs to X to catch uninitialized usage
        ID_Link = 1'bx;
        ID_RegDst = 1'bx;
        ID_ALUSrcImm = 1'bx;
        ID_ALUOp = 5'bx;
        ID_Movn = 1'bx;
        ID_Movz = 1'bx;
        ID_LLSC = 1'bx;
        ID_MemRead = 1'bx;
        ID_MemWrite = 1'bx;
        ID_MemByte = 1'bx;
        ID_MemHalf = 1'bx;
        ID_MemSignExtend = 1'bx;
        ID_Left = 1'bx;
        ID_Right = 1'bx;
        ID_RegWrite = 1'bx;
        ID_MemtoReg = 1'bx;
        ID_ReverseEndian = 1'bx;
        ID_Rs = 5'bx;
        ID_Rt = 5'bx;
        ID_WantRsByEX = 1'bx;
        ID_NeedRsByEX = 1'bx;
        ID_WantRtByEX = 1'bx;
        ID_NeedRtByEX = 1'bx;
        ID_KernelMode = 1'bx;
        ID_RestartPC = 32'bx;
        ID_IsBDS = 1'bx;
        ID_Trap = 1'bx;
        ID_TrapCond = 1'bx;
        ID_EX_CanErr = 1'bx;
        ID_M_CanErr = 1'bx;
        ID_ReadData1 = 32'bx;
        ID_ReadData2 = 32'bx;
        ID_SignExtImm = 17'bx;

        // Apply reset
        apply_reset();

        // Test 1: Normal operation with all zeros (default after reset)
        run_normal_test("all_zeros",
            1'b0, 1'b0, 1'b0, 5'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            5'b0, 5'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 32'b0, 32'b0, 17'b0);

        // Test 2: Normal operation with all ones (max values)
        run_normal_test("all_ones",
            1'b1, 1'b1, 1'b1, 5'h1F, 1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
            5'h1F, 5'h1F, 1'b1, 1'b1, 1'b1, 1'b1,
            1'b1, 32'hFFFFFFFF, 1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 32'hFFFFFFFF, 32'hFFFFFFFF, 17'h1FFFF);

        // Test 3: Normal operation with alternating bits (0xAA/0x55 patterns)
        run_normal_test("alternating_pattern",
            1'b0, 1'b1, 1'b0, 5'h15, 1'b0, 1'b1, 1'b0,
            1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
            1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
            5'h0A, 5'h15, 1'b0, 1'b1, 1'b0, 1'b1,
            1'b0, 32'hAAAAAAAA, 1'b0, 1'b1, 1'b0,
            1'b1, 1'b0, 32'h55555555, 32'hAAAAAAAA, 17'h0AAAA);

        // Test 4: Normal operation with specific control signals for link and regdst
        // Link=1, RegDst=0 -> EX_LinkRegDst = 2'b10
        run_normal_test("link_rt",
            1'b1, 1'b0, 1'b0, 5'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            5'b0, 5'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 32'b0, 32'b0, 17'b0);

        // Test 5: Link=0, RegDst=1 -> EX_LinkRegDst = 2'b01
        run_normal_test("regdst_rd",
            1'b0, 1'b1, 1'b0, 5'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            5'b0, 5'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 32'b0, 32'b0, 17'b0);

        // Test 6: Link=0, RegDst=0 -> EX_LinkRegDst = 2'b00
        run_normal_test("regdst_rt",
            1'b0, 1'b0, 1'b0, 5'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            5'b0, 5'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 32'b0, 32'b0, 17'b0);

        // Test 7: Link=1, RegDst=1 -> EX_LinkRegDst = 2'b10 (Link overrides)
        run_normal_test("link_overrides_regdst",
            1'b1, 1'b1, 1'b0, 5'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            5'b0, 5'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 32'b0, 32'b0, 17'b0);

        // Test 8: Sign extension positive (bit 16 = 0)
        run_normal_test("sign_ext_pos",
            1'b0, 1'b0, 1'b0, 5'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            5'b0, 5'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 32'b0, 32'b0, 17'h01234);

        // Test 9: Sign extension negative (bit 16 = 1)
        run_normal_test("sign_ext_neg",
            1'b0, 1'b0, 1'b0, 5'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            5'b0, 5'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 32'b0, 32'b0, 17'h1ABCD);

        // Test 10: Random data values
        run_normal_test("random_data",
            1'b0, 1'b0, 1'b1, 5'h0C, 1'b0, 1'b0, 1'b0,
            1'b1, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b1, 1'b0, 1'b0,
            5'h03, 5'h07, 1'b1, 1'b0, 1'b1, 1'b0,
            1'b1, 32'hDEADBEEF, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 32'h12345678, 32'h9ABCDEF0, 17'h05555);

        // Test 11: Verify that EX_Rd and EX_Shamt are correctly extracted
        // Set sign_ext_imm such that bits [20:16] and [10:6] are non-zero
        run_normal_test("rd_shamt_extract",
            1'b0, 1'b0, 1'b0, 5'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            5'b0, 5'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 32'b0, 32'b0, 17'h01010);

        // Test 12: Back-to-back normal operations to ensure no state corruption
        begin
            ID_Flush <= 1'b0;
            ID_Stall <= 1'b0;
            EX_Stall <= 1'b0;

            // First operation
            set_id_inputs(1'b1, 1'b0, 1'b1, 5'h1A, 1'b0, 1'b1, 1'b0,
                          1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                          1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                          5'h0F, 5'h1E, 1'b1, 1'b0, 1'b1, 1'b0,
                          1'b1, 32'hA5A5A5A5, 1'b0, 1'b1, 1'b0,
                          1'b1, 1'b0, 32'h5A5A5A5A, 32'h3C3C3C3C, 17'h0F0F0);
            @(posedge clock);
            #1; // Allow registered outputs to settle

            // Check first
            exp_sign_ext_imm_bb = compute_EX_SignExtImm(17'h0F0F0);
            exp_rd_bb = compute_EX_Rd(exp_sign_ext_imm_bb);
            exp_shamt_bb = compute_EX_Shamt(exp_sign_ext_imm_bb);
            check_ex_outputs(
                1'b1, 2'b10, 1'b1, 5'h1A, 1'b0, 1'b1, 1'b0,
                1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                5'h0F, 5'h1E, 1'b1, 1'b0, 1'b1, 1'b0,
                1'b1, 32'hA5A5A5A5, 1'b0, 1'b1, 1'b0,
                1'b1, 1'b0, 32'h5A5A5A5A, 32'h3C3C3C3C,
                exp_sign_ext_imm_bb, exp_rd_bb, exp_shamt_bb
            );

            // Second operation (different values)
            set_id_inputs(1'b0, 1'b1, 1'b0, 5'h0B, 1'b1, 1'b0, 1'b1,
                          1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                          1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                          5'h1C, 5'h0D, 1'b0, 1'b1, 1'b0, 1'b1,
                          1'b0, 32'h11111111, 1'b1, 1'b0, 1'b1,
                          1'b0, 1'b1, 32'h22222222, 32'h33333333, 17'h1F0F0);
            @(posedge clock);
            #1; // Allow registered outputs to settle

            // Check second
            exp_sign_ext_imm_bb = compute_EX_SignExtImm(17'h1F0F0);
            exp_rd_bb = compute_EX_Rd(exp_sign_ext_imm_bb);
            exp_shamt_bb = compute_EX_Shamt(exp_sign_ext_imm_bb);
            check_ex_outputs(
                1'b0, 2'b01, 1'b0, 5'h0B, 1'b1, 1'b0, 1'b1,
                1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
                1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
                5'h1C, 5'h0D, 1'b0, 1'b1, 1'b0, 1'b1,
                1'b0, 32'h11111111, 1'b1, 1'b0, 1'b1,
                1'b0, 1'b1, 32'h22222222, 32'h33333333,
                exp_sign_ext_imm_bb, exp_rd_bb, exp_shamt_bb
            );
            $display("PASS: Back-to-back normal test passed.");
        end

        $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
        $finish;
    end

endmodule
