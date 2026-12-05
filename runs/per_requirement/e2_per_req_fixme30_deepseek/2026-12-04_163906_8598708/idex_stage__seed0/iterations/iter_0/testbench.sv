`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // Clock generation
    logic clock = 0;
    always #5 clock = ~clock;
    
    // DUT inputs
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
    
    // Task to check all outputs are zero
    task check_reset_outputs;
        begin
            if (EX_Link !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Link not zero after reset"); end
            if (EX_LinkRegDst !== 2'b00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_LinkRegDst not zero after reset"); end
            if (EX_ALUSrcImm !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUSrcImm not zero after reset"); end
            if (EX_ALUOp !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUOp not zero after reset"); end
            if (EX_Movn !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Movn not zero after reset"); end
            if (EX_Movz !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Movz not zero after reset"); end
            if (EX_LLSC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_LLSC not zero after reset"); end
            if (EX_MemRead !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemRead not zero after reset"); end
            if (EX_MemWrite !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemWrite not zero after reset"); end
            if (EX_MemByte !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemByte not zero after reset"); end
            if (EX_MemHalf !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemHalf not zero after reset"); end
            if (EX_MemSignExtend !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemSignExtend not zero after reset"); end
            if (EX_Left !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Left not zero after reset"); end
            if (EX_Right !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Right not zero after reset"); end
            if (EX_RegWrite !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_RegWrite not zero after reset"); end
            if (EX_MemtoReg !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemtoReg not zero after reset"); end
            if (EX_ReverseEndian !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReverseEndian not zero after reset"); end
            if (EX_Rs !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rs not zero after reset"); end
            if (EX_Rt !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rt not zero after reset"); end
            if (EX_WantRsByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_WantRsByEX not zero after reset"); end
            if (EX_NeedRsByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRsByEX not zero after reset"); end
            if (EX_WantRtByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_WantRtByEX not zero after reset"); end
            if (EX_NeedRtByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRtByEX not zero after reset"); end
            if (EX_KernelMode !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_KernelMode not zero after reset"); end
            if (EX_RestartPC !== 32'h00000000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_RestartPC not zero after reset"); end
            if (EX_IsBDS !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_IsBDS not zero after reset"); end
            if (EX_Trap !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Trap not zero after reset"); end
            if (EX_TrapCond !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_TrapCond not zero after reset"); end
            if (EX_EX_CanErr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_EX_CanErr not zero after reset"); end
            if (EX_M_CanErr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_M_CanErr not zero after reset"); end
            if (EX_ReadData1 !== 32'h00000000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData1 not zero after reset"); end
            if (EX_ReadData2 !== 32'h00000000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData2 not zero after reset"); end
            if (EX_SignExtImm !== 32'h00000000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_SignExtImm not zero after reset"); end
            if (EX_Rd !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rd not zero after reset"); end
            if (EX_Shamt !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Shamt not zero after reset"); end
        end
    endtask
    
    // Task to apply non-zero inputs
    task apply_nonzero_inputs;
        begin
            ID_Flush = 0;
            ID_Stall = 0;
            EX_Stall = 0;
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
            ID_SignExtImm = 17'h1ABCD;
        end
    endtask
    
    // Task to apply zero inputs
    task apply_zero_inputs;
        begin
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
        end
    endtask
    
    // Test 1: reset_active - basic reset
    initial begin
        // Initialize inputs
        apply_zero_inputs();
        reset = 1;
        
        // Wait for reset to take effect
        @(posedge clock);
        #1;
        check_reset_outputs();
        
        // Test 2: reset_with_stall
        // Load non-zero data first
        apply_nonzero_inputs();
        reset = 0;
        @(posedge clock);
        #1;
        
        // Now assert reset with stall conditions
        reset = 1;
        ID_Stall = 1;
        EX_Stall = 1;
        @(posedge clock);
        #1;
        check_reset_outputs();
        
        // Test 3: reset_with_flush
        // Load non-zero data again
        apply_nonzero_inputs();
        reset = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        @(posedge clock);
        #1;
        
        // Now assert reset with flush
        reset = 1;
        ID_Flush = 1;
        @(posedge clock);
        #1;
        check_reset_outputs();
        
        // Test 4: reset with both stall and flush
        apply_nonzero_inputs();
        reset = 0;
        ID_Flush = 0;
        @(posedge clock);
        #1;
        
        reset = 1;
        ID_Stall = 1;
        EX_Stall = 1;
        ID_Flush = 1;
        @(posedge clock);
        #1;
        check_reset_outputs();
        
        // Test 5: reset with all control signals high
        apply_nonzero_inputs();
        reset = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Flush = 0;
        @(posedge clock);
        #1;
        
        reset = 1;
        ID_Stall = 1;
        EX_Stall = 1;
        ID_Flush = 1;
        @(posedge clock);
        #1;
        check_reset_outputs();
        
        // Test 6: reset while inputs are changing
        apply_nonzero_inputs();
        reset = 0;
        @(posedge clock);
        #1;
        
        // Change inputs and assert reset simultaneously
        reset = 1;
        ID_Link = 0;
        ID_RegDst = 1;
        ID_ALUOp = 5'b11111;
        ID_Rs = 5'b11111;
        ID_Rt = 5'b11111;
        ID_RestartPC = 32'hFFFFFFFF;
        ID_ReadData1 = 32'hFFFFFFFF;
        ID_ReadData2 = 32'hFFFFFFFF;
        ID_SignExtImm = 17'h1FFFF;
        @(posedge clock);
        #1;
        check_reset_outputs();
        
        // Test 7: reset deassertion - ensure normal operation resumes
        apply_nonzero_inputs();
        reset = 0;
        @(posedge clock);
        #1;
        
        // Check that data propagates after reset deassertion
        if (EX_Link !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Link not propagated after reset deassertion"); end
        if (EX_ALUOp !== 5'b10101) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUOp not propagated after reset deassertion"); end
        if (EX_Rs !== 5'b10101) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rs not propagated after reset deassertion"); end
        if (EX_Rt !== 5'b01010) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rt not propagated after reset deassertion"); end
        if (EX_RestartPC !== 32'hDEADBEEF) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_RestartPC not propagated after reset deassertion"); end
        if (EX_ReadData1 !== 32'h12345678) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData1 not propagated after reset deassertion"); end
        if (EX_ReadData2 !== 32'h9ABCDEF0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData2 not propagated after reset deassertion"); end
        
        // Test 8: reset with all inputs at max values
        apply_nonzero_inputs();
        reset = 0;
        @(posedge clock);
        #1;
        
        reset = 1;
        ID_ALUOp = 5'b11111;
        ID_Rs = 5'b11111;
        ID_Rt = 5'b11111;
        ID_RestartPC = 32'hFFFFFFFF;
        ID_ReadData1 = 32'hFFFFFFFF;
        ID_ReadData2 = 32'hFFFFFFFF;
        ID_SignExtImm = 17'h1FFFF;
        @(posedge clock);
        #1;
        check_reset_outputs();
        
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_SIGN_EXTEND_IMMEDIATE =====
module tb_REQ_SIGN_EXTEND_IMMEDIATE;
    reg __req_done = 1'b0;
    // DUT signals
    reg clock = 0;
    reg reset;
    reg ID_Flush, ID_Stall, EX_Stall;
    reg ID_Link, ID_RegDst, ID_ALUSrcImm;
    reg [4:0] ID_ALUOp;
    reg ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
    reg ID_MemByte, ID_MemHalf, ID_MemSignExtend, ID_Left, ID_Right;
    reg ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
    reg [4:0] ID_Rs, ID_Rt;
    reg ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
    reg ID_KernelMode;
    reg [31:0] ID_RestartPC;
    reg ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
    reg [31:0] ID_ReadData1, ID_ReadData2;
    reg [16:0] ID_SignExtImm;
    
    // DUT outputs
    wire EX_Link;
    wire [1:0] EX_LinkRegDst;
    wire EX_ALUSrcImm;
    wire [4:0] EX_ALUOp;
    wire EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite;
    wire EX_MemByte, EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right;
    wire EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
    wire [4:0] EX_Rs, EX_Rt;
    wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
    wire EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
    wire [31:0] EX_ReadData1, EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0] EX_Rd, EX_Shamt;
    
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
    
    // Clock generation
    always #5 clock = ~clock;
    
    // Task to apply stimulus and check sign extension
    task check_sign_extend;
        input [16:0] imm_in;
        input [31:0] expected;
        input string scenario;
        begin
            // Apply stimulus
            @(negedge clock);
            reset = 0;
            ID_Flush = 0;
            ID_Stall = 0;
            EX_Stall = 0;
            ID_SignExtImm = imm_in;
            // Set other inputs to known values
            ID_Link = 0;
            ID_RegDst = 0;
            ID_ALUSrcImm = 0;
            ID_ALUOp = 5'b0;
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
            ID_Rs = 5'b0;
            ID_Rt = 5'b0;
            ID_WantRsByEX = 0;
            ID_NeedRsByEX = 0;
            ID_WantRtByEX = 0;
            ID_NeedRtByEX = 0;
            ID_KernelMode = 0;
            ID_RestartPC = 32'b0;
            ID_IsBDS = 0;
            ID_Trap = 0;
            ID_TrapCond = 0;
            ID_EX_CanErr = 0;
            ID_M_CanErr = 0;
            ID_ReadData1 = 32'b0;
            ID_ReadData2 = 32'b0;
            
            // Wait for rising edge to capture
            @(posedge clock);
            #1; // Small delay for output settling
            
            // Check sign extension
            if (EX_SignExtImm !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] %s: expected %h, got %h", 
                       scenario, expected, EX_SignExtImm); end
            end
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize all inputs
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_SignExtImm = 17'b0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 5'b0;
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
        ID_Rs = 5'b0;
        ID_Rt = 5'b0;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 32'b0;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 32'b0;
        ID_ReadData2 = 32'b0;
        
        // Apply reset
        @(negedge clock);
        @(posedge clock);
        #1;
        reset = 0;
        
        // Test 1: Positive immediate (bit 16 = 0)
        check_sign_extend(17'h00001, 32'h00000001, "positive_immediate");
        
        // Test 2: Positive immediate with high bits set but bit 16 = 0
        check_sign_extend(17'h07FFF, 32'h00007FFF, "positive_immediate_max");
        
        // Test 3: Negative immediate (bit 16 = 1)
        check_sign_extend(17'h1FFFF, 32'hFFFFFFFF, "negative_immediate_min");
        
        // Test 4: Negative immediate with some bits set
        check_sign_extend(17'h10001, 32'hFFFF0001, "negative_immediate");
        
        // Test 5: Zero immediate
        check_sign_extend(17'h00000, 32'h00000000, "zero_immediate");
        
        // Test 6: Negative immediate with all bits set
        check_sign_extend(17'h1FFFF, 32'hFFFFFFFF, "negative_immediate_all_ones");
        
        // Test 7: Positive immediate with bit 15 set (largest positive)
        check_sign_extend(17'h0FFFF, 32'h0000FFFF, "positive_immediate_15bits");
        
        // Test 8: Negative immediate with only bit 16 set
        check_sign_extend(17'h10000, 32'hFFFF0000, "negative_immediate_sign_only");
        
        // All tests passed
        $display("PASS: [REQ_SIGN_EXTEND_IMMEDIATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_EXTRACT_FIELDS =====
module tb_REQ_EXTRACT_FIELDS;
    reg __req_done = 1'b0;
    // DUT signals
    logic clock;
    logic reset;
    logic ID_Flush, ID_Stall, EX_Stall;
    logic ID_Link, ID_RegDst, ID_ALUSrcImm;
    logic [4:0] ID_ALUOp;
    logic ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
    logic ID_MemByte, ID_MemHalf, ID_MemSignExtend, ID_Left, ID_Right;
    logic ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
    logic [4:0] ID_Rs, ID_Rt;
    logic ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
    logic ID_KernelMode;
    logic [31:0] ID_RestartPC;
    logic ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
    logic [31:0] ID_ReadData1, ID_ReadData2;
    logic [16:0] ID_SignExtImm;
    
    // DUT outputs
    logic EX_Link;
    logic [1:0] EX_LinkRegDst;
    logic EX_ALUSrcImm;
    logic [4:0] EX_ALUOp;
    logic EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite;
    logic EX_MemByte, EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right;
    logic EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
    logic [4:0] EX_Rs, EX_Rt;
    logic EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
    logic EX_KernelMode;
    logic [31:0] EX_RestartPC;
    logic EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
    logic [31:0] EX_ReadData1, EX_ReadData2;
    logic [31:0] EX_SignExtImm;
    logic [4:0] EX_Rd, EX_Shamt;
    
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
    
    // Clock generation
    initial clock = 0;
    always #5 clock = ~clock;
    
    // Task to apply stimulus and check
    task automatic check_extract(input [16:0] imm, input string test_name);
        logic [31:0] expected_signext;
        logic [4:0] expected_rd, expected_shamt;
        begin
            // Reset and setup
            reset = 1;
            ID_Flush = 0;
            ID_Stall = 0;
            EX_Stall = 0;
            @(posedge clock);
            #1;
            reset = 0;
            
            // Apply input
            ID_SignExtImm = imm;
            @(posedge clock);
            #1; // Sample after edge
            
            // Compute expected values
            expected_signext = {{15{imm[16]}}, imm};
            expected_rd = expected_signext[15:11];
            expected_shamt = expected_signext[10:6];
            
            // Check EX_SignExtImm
            if (EX_SignExtImm !== expected_signext) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] %s: EX_SignExtImm mismatch. Expected %h, got %h", 
                       test_name, expected_signext, EX_SignExtImm); end
            end
            
            // Check EX_Rd
            if (EX_Rd !== expected_rd) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] %s: EX_Rd mismatch. Expected %h, got %h", 
                       test_name, expected_rd, EX_Rd); end
            end
            
            // Check EX_Shamt
            if (EX_Shamt !== expected_shamt) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] %s: EX_Shamt mismatch. Expected %h, got %h", 
                       test_name, expected_shamt, EX_Shamt); end
            end
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize all inputs
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 5'b0;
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
        ID_Rs = 5'b0;
        ID_Rt = 5'b0;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 32'b0;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 32'b0;
        ID_ReadData2 = 32'b0;
        ID_SignExtImm = 17'b0;
        
        // Wait for reset to take effect
        @(posedge clock);
        #1;
        reset = 0;
        
        // Test 1: rd_field_nonzero - rd=5'b10101, shamt=5'b00000
        check_extract(17'b0_10101_00000_00000, "rd_field_nonzero");
        
        // Test 2: shamt_field_nonzero - rd=5'b00000, shamt=5'b11011
        check_extract(17'b0_00000_11011_00000, "shamt_field_nonzero");
        
        // Test 3: both_fields_zero - rd=5'b00000, shamt=5'b00000
        check_extract(17'b0_00000_00000_00000, "both_fields_zero");
        
        // Test 4: both fields nonzero (additional coverage)
        check_extract(17'b0_10101_11011_00000, "both_fields_nonzero");
        
        // Test 5: sign extension with nonzero fields
        check_extract(17'b1_10101_11011_00000, "sign_ext_with_fields");
        
        $display("PASS: [REQ_EXTRACT_FIELDS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] Testbench timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module idex_stage_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_SIGN_EXTEND_IMMEDIATE u_REQ_SIGN_EXTEND_IMMEDIATE();
    tb_REQ_EXTRACT_FIELDS u_REQ_EXTRACT_FIELDS();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_SIGN_EXTEND_IMMEDIATE.__req_done && u_REQ_EXTRACT_FIELDS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
