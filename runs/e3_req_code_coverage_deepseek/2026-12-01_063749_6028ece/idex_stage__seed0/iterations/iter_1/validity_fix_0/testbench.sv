`timescale 1ns/1ps

module tb_IDEX_Stage;

    // Clock generation
    logic clock = 0;
    always #5 clock = ~clock;

    // DUT signals
    logic reset;
    logic ID_Flush, ID_Stall, EX_Stall;
    logic ID_Link, ID_RegDst, ID_ALUSrcImm;
    logic [4:0] ID_ALUOp;
    logic ID_Movn, ID_Movz, ID_LLSC;
    logic ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf;
    logic ID_MemSignExtend, ID_Left, ID_Right;
    logic ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
    logic [4:0] ID_Rs, ID_Rt;
    logic ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
    logic ID_KernelMode;
    logic [31:0] ID_RestartPC;
    logic ID_IsBDS, ID_Trap, ID_TrapCond;
    logic ID_EX_CanErr, ID_M_CanErr;
    logic [31:0] ID_ReadData1, ID_ReadData2;
    logic [16:0] ID_SignExtImm;

    // DUT outputs
    logic EX_Link;
    logic [1:0] EX_LinkRegDst;
    logic EX_ALUSrcImm;
    logic [4:0] EX_ALUOp;
    logic EX_Movn, EX_Movz, EX_LLSC;
    logic EX_MemRead, EX_MemWrite, EX_MemByte, EX_MemHalf;
    logic EX_MemSignExtend, EX_Left, EX_Right;
    logic EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
    logic [4:0] EX_Rs, EX_Rt;
    logic EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
    logic EX_KernelMode;
    logic [31:0] EX_RestartPC;
    logic EX_IsBDS, EX_Trap, EX_TrapCond;
    logic EX_EX_CanErr, EX_M_CanErr;
    logic [31:0] EX_ReadData1, EX_ReadData2;
    logic [31:0] EX_SignExtImm;
    logic [4:0] EX_Rd, EX_Shamt;

    // Testbench local variables
    int test_count = 0;
    logic [31:0] expected_signext;
    logic [1:0] expected_linkregdst;
    logic [4:0] expected_rd, expected_shamt;
    logic expected_regdst; // Track ID_RegDst for link reg dst check

    // DUT instantiation
    IDEX_Stage dut (
        .clock(clock),
        .reset(reset),
        .ID_Flush(ID_Flush),
        .ID_Stall(ID_Stall),
        .EX_Stall(EX_Stall),
        .ID_Link(ID_Link),
        .ID_RegDst(ID_RegDst),
        .ID_ALUSrcImm(ID_ALUSrcImm),
        .ID_ALUOp(ID_ALUOp),
        .ID_Movn(ID_Movn),
        .ID_Movz(ID_Movz),
        .ID_LLSC(ID_LLSC),
        .ID_MemRead(ID_MemRead),
        .ID_MemWrite(ID_MemWrite),
        .ID_MemByte(ID_MemByte),
        .ID_MemHalf(ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left(ID_Left),
        .ID_Right(ID_Right),
        .ID_RegWrite(ID_RegWrite),
        .ID_MemtoReg(ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs(ID_Rs),
        .ID_Rt(ID_Rt),
        .ID_WantRsByEX(ID_WantRsByEX),
        .ID_NeedRsByEX(ID_NeedRsByEX),
        .ID_WantRtByEX(ID_WantRtByEX),
        .ID_NeedRtByEX(ID_NeedRtByEX),
        .ID_KernelMode(ID_KernelMode),
        .ID_RestartPC(ID_RestartPC),
        .ID_IsBDS(ID_IsBDS),
        .ID_Trap(ID_Trap),
        .ID_TrapCond(ID_TrapCond),
        .ID_EX_CanErr(ID_EX_CanErr),
        .ID_M_CanErr(ID_M_CanErr),
        .ID_ReadData1(ID_ReadData1),
        .ID_ReadData2(ID_ReadData2),
        .ID_SignExtImm(ID_SignExtImm),
        .EX_Link(EX_Link),
        .EX_LinkRegDst(EX_LinkRegDst),
        .EX_ALUSrcImm(EX_ALUSrcImm),
        .EX_ALUOp(EX_ALUOp),
        .EX_Movn(EX_Movn),
        .EX_Movz(EX_Movz),
        .EX_LLSC(EX_LLSC),
        .EX_MemRead(EX_MemRead),
        .EX_MemWrite(EX_MemWrite),
        .EX_MemByte(EX_MemByte),
        .EX_MemHalf(EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left(EX_Left),
        .EX_Right(EX_Right),
        .EX_RegWrite(EX_RegWrite),
        .EX_MemtoReg(EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs(EX_Rs),
        .EX_Rt(EX_Rt),
        .EX_WantRsByEX(EX_WantRsByEX),
        .EX_NeedRsByEX(EX_NeedRsByEX),
        .EX_WantRtByEX(EX_WantRtByEX),
        .EX_NeedRtByEX(EX_NeedRtByEX),
        .EX_KernelMode(EX_KernelMode),
        .EX_RestartPC(EX_RestartPC),
        .EX_IsBDS(EX_IsBDS),
        .EX_Trap(EX_Trap),
        .EX_TrapCond(EX_TrapCond),
        .EX_EX_CanErr(EX_EX_CanErr),
        .EX_M_CanErr(EX_M_CanErr),
        .EX_ReadData1(EX_ReadData1),
        .EX_ReadData2(EX_ReadData2),
        .EX_SignExtImm(EX_SignExtImm),
        .EX_Rd(EX_Rd),
        .EX_Shamt(EX_Shamt)
    );

    // Task to apply reset
    task apply_reset;
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        // Set all inputs to non-zero values to verify reset clears them
        ID_Link = 1;
        ID_RegDst = 1;
        ID_ALUSrcImm = 1;
        ID_ALUOp = 5'b10101;
        ID_Movn = 1;
        ID_Movz = 1;
        ID_LLSC = 1;
        ID_MemRead = 1;
        ID_MemWrite = 1;
        ID_MemByte = 1;
        ID_MemHalf = 1;
        ID_MemSignExtend = 1;
        ID_Left = 1;
        ID_Right = 1;
        ID_RegWrite = 1;
        ID_MemtoReg = 1;
        ID_ReverseEndian = 1;
        ID_Rs = 5'b10101;
        ID_Rt = 5'b01010;
        ID_WantRsByEX = 1;
        ID_NeedRsByEX = 1;
        ID_WantRtByEX = 1;
        ID_NeedRtByEX = 1;
        ID_KernelMode = 1;
        ID_RestartPC = 32'hDEADBEEF;
        ID_IsBDS = 1;
        ID_Trap = 1;
        ID_TrapCond = 1;
        ID_EX_CanErr = 1;
        ID_M_CanErr = 1;
        ID_ReadData1 = 32'h12345678;
        ID_ReadData2 = 32'h9ABCDEF0;
        ID_SignExtImm = 17'h1FFFF;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
    endtask

    // Task to set default inputs
    task set_default_inputs;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 5'b00000;
        ID_Movn = 0;
        ID_Movz = 0;
        ID_LLSC = 0;
        ID_MemRead = 0;
        ID_MemWrite = 0;
        ID_MemByte = 0;
        ID_MemHalf = 0;
        ID_MemSignExtend = 0;
        ID_Left = 0;
        ID_Right = 0;
        ID_RegWrite = 0;
        ID_MemtoReg = 0;
        ID_ReverseEndian = 0;
        ID_Rs = 5'b00000;
        ID_Rt = 5'b00000;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 32'h00000000;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 32'h00000000;
        ID_ReadData2 = 32'h00000000;
        ID_SignExtImm = 17'h00000;
    endtask

    // Task to check reset state
    task check_reset_state;
        // [REQ_RESET] Check all outputs are zero
        if (EX_Link !== 0) $fatal(1, "[REQ_RESET] EX_Link not cleared after reset");
        if (EX_LinkRegDst !== 2'b00) $fatal(1, "[REQ_RESET] EX_LinkRegDst not cleared after reset");
        if (EX_ALUSrcImm !== 0) $fatal(1, "[REQ_RESET] EX_ALUSrcImm not cleared after reset");
        if (EX_ALUOp !== 5'b00000) $fatal(1, "[REQ_RESET] EX_ALUOp not cleared after reset");
        if (EX_Movn !== 0) $fatal(1, "[REQ_RESET] EX_Movn not cleared after reset");
        if (EX_Movz !== 0) $fatal(1, "[REQ_RESET] EX_Movz not cleared after reset");
        if (EX_LLSC !== 0) $fatal(1, "[REQ_RESET] EX_LLSC not cleared after reset");
        if (EX_MemRead !== 0) $fatal(1, "[REQ_RESET] EX_MemRead not cleared after reset");
        if (EX_MemWrite !== 0) $fatal(1, "[REQ_RESET] EX_MemWrite not cleared after reset");
        if (EX_MemByte !== 0) $fatal(1, "[REQ_RESET] EX_MemByte not cleared after reset");
        if (EX_MemHalf !== 0) $fatal(1, "[REQ_RESET] EX_MemHalf not cleared after reset");
        if (EX_MemSignExtend !== 0) $fatal(1, "[REQ_RESET] EX_MemSignExtend not cleared after reset");
        if (EX_Left !== 0) $fatal(1, "[REQ_RESET] EX_Left not cleared after reset");
        if (EX_Right !== 0) $fatal(1, "[REQ_RESET] EX_Right not cleared after reset");
        if (EX_RegWrite !== 0) $fatal(1, "[REQ_RESET] EX_RegWrite not cleared after reset");
        if (EX_MemtoReg !== 0) $fatal(1, "[REQ_RESET] EX_MemtoReg not cleared after reset");
        if (EX_ReverseEndian !== 0) $fatal(1, "[REQ_RESET] EX_ReverseEndian not cleared after reset");
        if (EX_Rs !== 5'b00000) $fatal(1, "[REQ_RESET] EX_Rs not cleared after reset");
        if (EX_Rt !== 5'b00000) $fatal(1, "[REQ_RESET] EX_Rt not cleared after reset");
        if (EX_WantRsByEX !== 0) $fatal(1, "[REQ_RESET] EX_WantRsByEX not cleared after reset");
        if (EX_NeedRsByEX !== 0) $fatal(1, "[REQ_RESET] EX_NeedRsByEX not cleared after reset");
        if (EX_WantRtByEX !== 0) $fatal(1, "[REQ_RESET] EX_WantRtByEX not cleared after reset");
        if (EX_NeedRtByEX !== 0) $fatal(1, "[REQ_RESET] EX_NeedRtByEX not cleared after reset");
        if (EX_KernelMode !== 0) $fatal(1, "[REQ_RESET] EX_KernelMode not cleared after reset");
        if (EX_RestartPC !== 32'h00000000) $fatal(1, "[REQ_RESET] EX_RestartPC not cleared after reset");
        if (EX_IsBDS !== 0) $fatal(1, "[REQ_RESET] EX_IsBDS not cleared after reset");
        if (EX_Trap !== 0) $fatal(1, "[REQ_RESET] EX_Trap not cleared after reset");
        if (EX_TrapCond !== 0) $fatal(1, "[REQ_RESET] EX_TrapCond not cleared after reset");
        if (EX_EX_CanErr !== 0) $fatal(1, "[REQ_RESET] EX_EX_CanErr not cleared after reset");
        if (EX_M_CanErr !== 0) $fatal(1, "[REQ_RESET] EX_M_CanErr not cleared after reset");
        if (EX_ReadData1 !== 32'h00000000) $fatal(1, "[REQ_RESET] EX_ReadData1 not cleared after reset");
        if (EX_ReadData2 !== 32'h00000000) $fatal(1, "[REQ_RESET] EX_ReadData2 not cleared after reset");
        if (EX_SignExtImm !== 32'h00000000) $fatal(1, "[REQ_RESET] EX_SignExtImm not cleared after reset");
        if (EX_Rd !== 5'b00000) $fatal(1, "[REQ_RESET] EX_Rd not cleared after reset");
        if (EX_Shamt !== 5'b00000) $fatal(1, "[REQ_RESET] EX_Shamt not cleared after reset");
    endtask

    // Task to check normal pass-through
    task check_normal_pass;
        // [REQ_NORMAL_PASS_THROUGH] Check all outputs match inputs
        if (EX_Link !== ID_Link) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Link mismatch");
        if (EX_ALUSrcImm !== ID_ALUSrcImm) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ALUSrcImm mismatch");
        if (EX_ALUOp !== ID_ALUOp) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ALUOp mismatch");
        if (EX_Movn !== ID_Movn) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Movn mismatch");
        if (EX_Movz !== ID_Movz) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Movz mismatch");
        if (EX_LLSC !== ID_LLSC) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_LLSC mismatch");
        if (EX_MemRead !== ID_MemRead) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemRead mismatch");
        if (EX_MemWrite !== ID_MemWrite) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemWrite mismatch");
        if (EX_MemByte !== ID_MemByte) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemByte mismatch");
        if (EX_MemHalf !== ID_MemHalf) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemHalf mismatch");
        if (EX_MemSignExtend !== ID_MemSignExtend) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemSignExtend mismatch");
        if (EX_Left !== ID_Left) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Left mismatch");
        if (EX_Right !== ID_Right) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Right mismatch");
        if (EX_RegWrite !== ID_RegWrite) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_RegWrite mismatch");
        if (EX_MemtoReg !== ID_MemtoReg) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemtoReg mismatch");
        if (EX_ReverseEndian !== ID_ReverseEndian) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ReverseEndian mismatch");
        if (EX_Rs !== ID_Rs) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Rs mismatch");
        if (EX_Rt !== ID_Rt) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Rt mismatch");
        if (EX_WantRsByEX !== ID_WantRsByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_WantRsByEX mismatch");
        if (EX_NeedRsByEX !== ID_NeedRsByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_NeedRsByEX mismatch");
        if (EX_WantRtByEX !== ID_WantRtByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_WantRtByEX mismatch");
        if (EX_NeedRtByEX !== ID_NeedRtByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_NeedRtByEX mismatch");
        if (EX_KernelMode !== ID_KernelMode) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_KernelMode mismatch");
        if (EX_RestartPC !== ID_RestartPC) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_RestartPC mismatch");
        if (EX_IsBDS !== ID_IsBDS) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_IsBDS mismatch");
        if (EX_Trap !== ID_Trap) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Trap mismatch");
        if (EX_TrapCond !== ID_TrapCond) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_TrapCond mismatch");
        if (EX_EX_CanErr !== ID_EX_CanErr) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_EX_CanErr mismatch");
        if (EX_M_CanErr !== ID_M_CanErr) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_M_CanErr mismatch");
        if (EX_ReadData1 !== ID_ReadData1) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ReadData1 mismatch");
        if (EX_ReadData2 !== ID_ReadData2) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ReadData2 mismatch");
    endtask

    // Task to check sign extension
    task check_signext;
        // [REQ_SIGN_EXTEND_IMMEDIATE]
        if (ID_SignExtImm[16]) begin
            expected_signext = {15'h7FFF, ID_SignExtImm};
        end else begin
            expected_signext = {15'h0000, ID_SignExtImm};
        end
        if (EX_SignExtImm !== expected_signext) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] Sign extension mismatch");
    endtask

    // Task to check link reg dst
    task check_linkregdst;
        // [REQ_LINK_REG_DST]
        if (EX_Link) begin
            expected_linkregdst = 2'b10;
        end else if (expected_regdst) begin
            expected_linkregdst = 2'b01;
        end else begin
            expected_linkregdst = 2'b00;
        end
        if (EX_LinkRegDst !== expected_linkregdst) $fatal(1, "[REQ_LINK_REG_DST] EX_LinkRegDst mismatch");
    endtask

    // Task to check extracted fields
    task check_extract;
        // [REQ_EXTRACT_FIELDS]
        expected_rd = EX_SignExtImm[15:11];
        expected_shamt = EX_SignExtImm[10:6];
        if (EX_Rd !== expected_rd) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Rd mismatch");
        if (EX_Shamt !== expected_shamt) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Shamt mismatch");
    endtask

    // Task to check ID_Stall/ID_Flush behavior
    task check_id_stall_flush;
        // [REQ_ID_STALL_OR_FLUSH] Check cleared signals
        if (EX_ALUOp !== 5'b00000) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ALUOp not cleared");
        if (EX_MemRead !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_MemRead not cleared");
        if (EX_MemWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_MemWrite not cleared");
        if (EX_RegWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_RegWrite not cleared");
        if (EX_Trap !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Trap not cleared");
        if (EX_EX_CanErr !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_EX_CanErr not cleared");
        if (EX_M_CanErr !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_M_CanErr not cleared");
        if (EX_WantRsByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_WantRsByEX not cleared");
        if (EX_NeedRsByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_NeedRsByEX not cleared");
        if (EX_WantRtByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_WantRtByEX not cleared");
        if (EX_NeedRtByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_NeedRtByEX not cleared");
        // Check other signals still pass through
        if (EX_Link !== ID_Link) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Link mismatch");
        if (EX_ALUSrcImm !== ID_ALUSrcImm) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ALUSrcImm mismatch");
        if (EX_Rs !== ID_Rs) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Rs mismatch");
        if (EX_Rt !== ID_Rt) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Rt mismatch");
        if (EX_ReadData1 !== ID_ReadData1) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ReadData1 mismatch");
        if (EX_ReadData2 !== ID_ReadData2) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ReadData2 mismatch");
    endtask

    // Task to check EX_Stall behavior
    task check_ex_stall;
        // [REQ_EX_STALL] Check all outputs hold their values
        // Capture current values before stall
        logic [31:0] prev_restartpc, prev_data1, prev_data2;
        logic [4:0] prev_aluop, prev_rs, prev_rt;
        logic prev_link, prev_regwrite, prev_memread;
        
        prev_restartpc = EX_RestartPC;
        prev_data1 = EX_ReadData1;
        prev_data2 = EX_ReadData2;
        prev_aluop = EX_ALUOp;
        prev_rs = EX_Rs;
        prev_rt = EX_Rt;
        prev_link = EX_Link;
        prev_regwrite = EX_RegWrite;
        prev_memread = EX_MemRead;
        
        // Apply stall
        EX_Stall = 1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        
        // Check values held
        if (EX_RestartPC !== prev_restartpc) $fatal(1, "[REQ_EX_STALL] EX_RestartPC changed during stall");
        if (EX_ReadData1 !== prev_data1) $fatal(1, "[REQ_EX_STALL] EX_ReadData1 changed during stall");
        if (EX_ReadData2 !== prev_data2) $fatal(1, "[REQ_EX_STALL] EX_ReadData2 changed during stall");
        if (EX_ALUOp !== prev_aluop) $fatal(1, "[REQ_EX_STALL] EX_ALUOp changed during stall");
        if (EX_Rs !== prev_rs) $fatal(1, "[REQ_EX_STALL] EX_Rs changed during stall");
        if (EX_Rt !== prev_rt) $fatal(1, "[REQ_EX_STALL] EX_Rt changed during stall");
        if (EX_Link !== prev_link) $fatal(1, "[REQ_EX_STALL] EX_Link changed during stall");
        if (EX_RegWrite !== prev_regwrite) $fatal(1, "[REQ_EX_STALL] EX_RegWrite changed during stall");
        if (EX_MemRead !== prev_memread) $fatal(1, "[REQ_EX_STALL] EX_MemRead changed during stall");
        
        EX_Stall = 0;
    endtask

    // Main test sequence
    initial begin
        // Initialize inputs
        set_default_inputs();
        
        // Test 1: [REQ_RESET] reset_active
        apply_reset();
        check_reset_state();
        test_count++;
        $display("Test %0d: reset_active passed", test_count);
        
        // Test 2: [REQ_RESET] reset_with_stall
        reset = 1;
        EX_Stall = 1;
        ID_Stall = 1;
        ID_Flush = 1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_reset_state();
        reset = 0;
        EX_Stall = 0;
        ID_Stall = 0;
        ID_Flush = 0;
        test_count++;
        $display("Test %0d: reset_with_stall passed", test_count);
        
        // Test 3: [REQ_RESET] reset_with_flush
        reset = 1;
        ID_Flush = 1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_reset_state();
        reset = 0;
        ID_Flush = 0;
        test_count++;
        $display("Test %0d: reset_with_flush passed", test_count);
        
        // Test 4: [REQ_NORMAL_PASS_THROUGH] normal_operation
        set_default_inputs();
        ID_Link = 1;
        ID_RegDst = 1;
        ID_ALUSrcImm = 1;
        ID_ALUOp = 5'b10101;
        ID_Movn = 1;
        ID_Movz = 1;
        ID_LLSC = 1;
        ID_MemRead = 1;
        ID_MemWrite = 1;
        ID_MemByte = 1;
        ID_MemHalf = 1;
        ID_MemSignExtend = 1;
        ID_Left = 1;
        ID_Right = 1;
        ID_RegWrite = 1;
        ID_MemtoReg = 1;
        ID_ReverseEndian = 1;
        ID_Rs = 5'b10101;
        ID_Rt = 5'b01010;
        ID_WantRsByEX = 1;
        ID_NeedRsByEX = 1;
        ID_WantRtByEX = 1;
        ID_NeedRtByEX = 1;
        ID_KernelMode = 1;
        ID_RestartPC = 32'hDEADBEEF;
        ID_IsBDS = 1;
        ID_Trap = 1;
        ID_TrapCond = 1;
        ID_EX_CanErr = 1;
        ID_M_CanErr = 1;
        ID_ReadData1 = 32'h12345678;
        ID_ReadData2 = 32'h9ABCDEF0;
        ID_SignExtImm = 17'h1FFFF;
        expected_regdst = ID_RegDst;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_normal_pass();
        check_signext();
        check_linkregdst();
        check_extract();
        test_count++;
        $display("Test %0d: normal_operation passed", test_count);
        
        // Test 5: [REQ_NORMAL_PASS_THROUGH] normal_with_data
        set_default_inputs();
        ID_ReadData1 = 32'hAAAAAAAA;
        ID_ReadData2 = 32'h55555555;
        ID_RestartPC = 32'h12345678;
        ID_SignExtImm = 17'h0AAAA;
        expected_regdst = ID_RegDst;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_normal_pass();
        check_signext();
        check_extract();
        test_count++;
        $display("Test %0d: normal_with_data passed", test_count);
        
        // Test 6: [REQ_NORMAL_PASS_THROUGH] normal_with_control
        set_default_inputs();
        ID_Link = 1;
        ID_RegDst = 1;
        ID_ALUOp = 5'b11111;
        ID_MemRead = 1;
        ID_MemWrite = 1;
        ID_RegWrite = 1;
        ID_Trap = 1;
        ID_EX_CanErr = 1;
        ID_M_CanErr = 1;
        ID_WantRsByEX = 1;
        ID_NeedRsByEX = 1;
        ID_WantRtByEX = 1;
        ID_NeedRtByEX = 1;
        expected_regdst = ID_RegDst;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_normal_pass();
        check_linkregdst();
        test_count++;
        $display("Test %0d: normal_with_control passed", test_count);
        
        // Test 7: [REQ_EX_STALL] ex_stall_active
        set_default_inputs();
        ID_ALUOp = 5'b01010;
        ID_ReadData1 = 32'h11111111;
        ID_RestartPC = 32'h22222222;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        // Now stall
        check_ex_stall();
        test_count++;
        $display("Test %0d: ex_stall_active passed", test_count);
        
        // Test 8: [REQ_EX_STALL] ex_stall_with_id_stall
        set_default_inputs();
        ID_ALUOp = 5'b00110;
        ID_ReadData1 = 32'h33333333;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        EX_Stall = 1;
        ID_Stall = 1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_ALUOp !== 5'b00110) $fatal(1, "[REQ_EX_STALL] EX_ALUOp changed during ex_stall_with_id_stall");
        if (EX_ReadData1 !== 32'h33333333) $fatal(1, "[REQ_EX_STALL] EX_ReadData1 changed during ex_stall_with_id_stall");
        EX_Stall = 0;
        ID_Stall = 0;
        test_count++;
        $display("Test %0d: ex_stall_with_id_stall passed", test_count);
        
        // Test 9: [REQ_EX_STALL] ex_stall_with_flush
        set_default_inputs();
        ID_ALUOp = 5'b01100;
        ID_ReadData1 = 32'h44444444;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        EX_Stall = 1;
        ID_Flush = 1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_ALUOp !== 5'b01100) $fatal(1, "[REQ_EX_STALL] EX_ALUOp changed during ex_stall_with_flush");
        if (EX_ReadData1 !== 32'h44444444) $fatal(1, "[REQ_EX_STALL] EX_ReadData1 changed during ex_stall_with_flush");
        EX_Stall = 0;
        ID_Flush = 0;
        test_count++;
        $display("Test %0d: ex_stall_with_flush passed", test_count);
        
        // Test 10: [REQ_EX_STALL] stall_with_changed_operand
        set_default_inputs();
        ID_ALUOp = 5'b10000;
        ID_ReadData1 = 32'h55555555;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        EX_Stall = 1;
        ID_ReadData1 = 32'h66666666;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        if (EX_ReadData1 !== 32'h55555555) $fatal(1, "[REQ_EX_STALL] EX_ReadData1 changed during stall_with_changed_operand");
        EX_Stall = 0;
        test_count++;
        $display("Test %0d: stall_with_changed_operand passed", test_count);
        
        // Test 11: [REQ_ID_STALL_OR_FLUSH] id_stall_active
        set_default_inputs();
        ID_ALUOp = 5'b10101;
        ID_MemRead = 1;
        ID_RegWrite = 1;
        ID_Trap = 1;
        ID_EX_CanErr = 1;
        ID_M_CanErr = 1;
        ID_WantRsByEX = 1;
        ID_NeedRsByEX = 1;
        ID_WantRtByEX = 1;
        ID_NeedRtByEX = 1;
        ID_Link = 1;
        ID_Rs = 5'b10101;
        ID_ReadData1 = 32'h77777777;
        ID_Stall = 1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_id_stall_flush();
        ID_Stall = 0;
        test_count++;
        $display("Test %0d: id_stall_active passed", test_count);
        
        // Test 12: [REQ_ID_STALL_OR_FLUSH] id_flush_active
        set_default_inputs();
        ID_ALUOp = 5'b11001;
        ID_MemWrite = 1;
        ID_RegWrite = 1;
        ID_Trap = 1;
        ID_EX_CanErr = 1;
        ID_M_CanErr = 1;
        ID_WantRsByEX = 1;
        ID_NeedRsByEX = 1;
        ID_WantRtByEX = 1;
        ID_NeedRtByEX = 1;
        ID_Link = 1;
        ID_Rs = 5'b01010;
        ID_ReadData1 = 32'h88888888;
        ID_Flush = 1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_id_stall_flush();
        ID_Flush = 0;
        test_count++;
        $display("Test %0d: id_flush_active passed", test_count);
        
        // Test 13: [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop
        set_default_inputs();
        ID_ALUOp = 5'b11111;
        ID_Link = 1;
        ID_Rs = 5'b11111;
        ID_ReadData1 = 32'h99999999;
        ID_Stall = 1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_id_stall_flush();
        ID_Stall = 0;
        test_count++;
        $display("Test %0d: id_stall_with_aluop passed", test_count);
        
        // Test 14: [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread
        set_default_inputs();
        ID_MemRead = 1;
        ID_Link = 1;
        ID_Rs = 5'b00001;
        ID_ReadData1 = 32'hAAAA5555;
        ID_Flush = 1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_id_stall_flush();
        ID_Flush = 0;
        test_count++;
        $display("Test %0d: id_flush_with_memread passed", test_count);
        
        // Test 15: [REQ_ID_STALL_OR_FLUSH] stall_with_register_write
        set_default_inputs();
        ID_RegWrite = 1;
        ID_Link = 1;
        ID_Rs = 5'b00010;
        ID_ReadData1 = 32'h5555AAAA;
        ID_Stall = 1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_id_stall_flush();
        ID_Stall = 0;
        test_count++;
        $display("Test %0d: stall_with_register_write passed", test_count);
        
        // Test 16: [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write
        set_default_inputs();
        ID_MemWrite = 1;
        ID_Link = 1;
        ID_Rs = 5'b00100;
        ID_ReadData1 = 32'h12344321;
        ID_Flush = 1;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_id_stall_flush();
        ID_Flush = 0;
        test_count++;
        $display("Test %0d: flush_with_memory_write passed", test_count);
        
        // Test 17: [REQ_SIGN_EXTEND_IMMEDIATE] positive_immediate
        set_default_inputs();
        ID_SignExtImm = 17'h0FFFF;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_signext();
        test_count++;
        $display("Test %0d: positive_immediate passed", test_count);
        
        // Test 18: [REQ_SIGN_EXTEND_IMMEDIATE] negative_immediate
        set_default_inputs();
        ID_SignExtImm = 17'h1FFFF;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_signext();
        test_count++;
        $display("Test %0d: negative_immediate passed", test_count);
        
        // Test 19: [REQ_SIGN_EXTEND_IMMEDIATE] zero_immediate
        set_default_inputs();
        ID_SignExtImm = 17'h00000;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_signext();
        test_count++;
        $display("Test %0d: zero_immediate passed", test_count);
        
        // Test 20: [REQ_LINK_REG_DST] link_operation
        set_default_inputs();
        ID_Link = 1;
        ID_RegDst = 0;
        expected_regdst = ID_RegDst;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_linkregdst();
        test_count++;
        $display("Test %0d: link_operation passed", test_count);
        
        // Test 21: [REQ_LINK_REG_DST] rd_destination
        set_default_inputs();
        ID_Link = 0;
        ID_RegDst = 1;
        expected_regdst = ID_RegDst;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_linkregdst();
        test_count++;
        $display("Test %0d: rd_destination passed", test_count);
        
        // Test 22: [REQ_LINK_REG_DST] rt_destination
        set_default_inputs();
        ID_Link = 0;
        ID_RegDst = 0;
        expected_regdst = ID_RegDst;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_linkregdst();
        test_count++;
        $display("Test %0d: rt_destination passed", test_count);
        
        // Test 23: [REQ_EXTRACT_FIELDS] rd_field_nonzero
        set_default_inputs();
        ID_SignExtImm = 17'h0F800; // rd = 11111, shamt = 00000
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_extract();
        test_count++;
        $display("Test %0d: rd_field_nonzero passed", test_count);
        
        // Test 24: [REQ_EXTRACT_FIELDS] shamt_field_nonzero
        set_default_inputs();
        ID_SignExtImm = 17'h007C0; // rd = 00000, shamt = 11111
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_extract();
        test_count++;
        $display("Test %0d: shamt_field_nonzero passed", test_count);
        
        // Test 25: [REQ_EXTRACT_FIELDS] both_fields_zero
        set_default_inputs();
        ID_SignExtImm = 17'h00000;
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        check_extract();
        test_count++;
        $display("Test %0d: both_fields_zero passed", test_count);
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
