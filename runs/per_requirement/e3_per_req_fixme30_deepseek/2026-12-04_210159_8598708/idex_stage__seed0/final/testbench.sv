`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT signals
    logic clock;
    logic reset;
    logic ID_Flush, ID_Stall, EX_Stall;
    logic ID_Link, ID_RegDst, ID_ALUSrcImm;
    logic [4:0] ID_ALUOp;
    logic ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
    logic ID_MemByte, ID_MemHalf, ID_MemSignExtend;
    logic ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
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
    logic EX_MemByte, EX_MemHalf, EX_MemSignExtend;
    logic EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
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
    
    // Task to check all outputs are zero
    task check_reset_outputs;
        begin
            if (EX_Link !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Link not zero after reset"); end
            if (EX_LinkRegDst !== 2'b00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_LinkRegDst not zero after reset"); end
            if (EX_ALUSrcImm !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUSrcImm not zero after reset"); end
            if (EX_ALUOp !== 5'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUOp not zero after reset"); end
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
            if (EX_Rs !== 5'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rs not zero after reset"); end
            if (EX_Rt !== 5'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rt not zero after reset"); end
            if (EX_WantRsByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_WantRsByEX not zero after reset"); end
            if (EX_NeedRsByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRsByEX not zero after reset"); end
            if (EX_WantRtByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_WantRtByEX not zero after reset"); end
            if (EX_NeedRtByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRtByEX not zero after reset"); end
            if (EX_KernelMode !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_KernelMode not zero after reset"); end
            if (EX_RestartPC !== 32'h0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_RestartPC not zero after reset"); end
            if (EX_IsBDS !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_IsBDS not zero after reset"); end
            if (EX_Trap !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Trap not zero after reset"); end
            if (EX_TrapCond !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_TrapCond not zero after reset"); end
            if (EX_EX_CanErr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_EX_CanErr not zero after reset"); end
            if (EX_M_CanErr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_M_CanErr not zero after reset"); end
            if (EX_ReadData1 !== 32'h0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData1 not zero after reset"); end
            if (EX_ReadData2 !== 32'h0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData2 not zero after reset"); end
            if (EX_SignExtImm !== 32'h0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_SignExtImm not zero after reset"); end
            if (EX_Rd !== 5'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rd not zero after reset"); end
            if (EX_Shamt !== 5'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Shamt not zero after reset"); end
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
            ID_RestartPC = 32'h0;
            ID_IsBDS = 0;
            ID_Trap = 0;
            ID_TrapCond = 0;
            ID_EX_CanErr = 0;
            ID_M_CanErr = 0;
            ID_ReadData1 = 32'h0;
            ID_ReadData2 = 32'h0;
            ID_SignExtImm = 17'h0;
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize inputs
        apply_zero_inputs();
        reset = 0;
        
        // Wait for reset to take effect
        @(posedge clock);
        #1;
        
        // Test 1: reset_active - basic reset
        reset = 1;
        apply_nonzero_inputs();
        @(posedge clock);
        #1;
        check_reset_outputs();
        reset = 0;
        
        // Test 2: reset_with_stall - reset with EX_Stall and ID_Stall asserted
        apply_nonzero_inputs();
        EX_Stall = 1;
        ID_Stall = 1;
        reset = 1;
        @(posedge clock);
        #1;
        check_reset_outputs();
        reset = 0;
        EX_Stall = 0;
        ID_Stall = 0;
        
        // Test 3: reset_with_flush - reset with ID_Flush asserted
        apply_nonzero_inputs();
        ID_Flush = 1;
        reset = 1;
        @(posedge clock);
        #1;
        check_reset_outputs();
        reset = 0;
        ID_Flush = 0;
        
        // Test 4: reset with all control signals asserted
        apply_nonzero_inputs();
        ID_Flush = 1;
        ID_Stall = 1;
        EX_Stall = 1;
        reset = 1;
        @(posedge clock);
        #1;
        check_reset_outputs();
        reset = 0;
        
        // Test 5: reset after data has been loaded
        // First load data
        apply_nonzero_inputs();
        reset = 0;
        @(posedge clock);
        #1;
        // Now apply reset
        reset = 1;
        @(posedge clock);
        #1;
        check_reset_outputs();
        reset = 0;
        
        // Test 6: reset with all zeros input
        apply_zero_inputs();
        reset = 1;
        @(posedge clock);
        #1;
        check_reset_outputs();
        reset = 0;
        
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_EX_STALL =====
module tb_REQ_EX_STALL;
    reg __req_done = 1'b0;
    // DUT signals
    logic clock;
    logic reset;
    logic ID_Flush, ID_Stall, EX_Stall;
    logic ID_Link, ID_RegDst, ID_ALUSrcImm;
    logic [4:0] ID_ALUOp;
    logic ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
    logic ID_MemByte, ID_MemHalf, ID_MemSignExtend;
    logic ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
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
    logic EX_MemByte, EX_MemHalf, EX_MemSignExtend;
    logic EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
    logic [4:0] EX_Rs, EX_Rt;
    logic EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
    logic EX_KernelMode;
    logic [31:0] EX_RestartPC;
    logic EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
    logic [31:0] EX_ReadData1, EX_ReadData2;
    logic [31:0] EX_SignExtImm;
    logic [4:0] EX_Rd, EX_Shamt;
    
    // Expected values
    logic exp_EX_Link, exp_EX_ALUSrcImm;
    logic [4:0] exp_EX_ALUOp;
    logic exp_EX_Movn, exp_EX_Movz, exp_EX_LLSC, exp_EX_MemRead, exp_EX_MemWrite;
    logic exp_EX_MemByte, exp_EX_MemHalf, exp_EX_MemSignExtend;
    logic exp_EX_Left, exp_EX_Right, exp_EX_RegWrite, exp_EX_MemtoReg, exp_EX_ReverseEndian;
    logic [4:0] exp_EX_Rs, exp_EX_Rt;
    logic exp_EX_WantRsByEX, exp_EX_NeedRsByEX, exp_EX_WantRtByEX, exp_EX_NeedRtByEX;
    logic exp_EX_KernelMode;
    logic [31:0] exp_EX_RestartPC;
    logic exp_EX_IsBDS, exp_EX_Trap, exp_EX_TrapCond, exp_EX_EX_CanErr, exp_EX_M_CanErr;
    logic [31:0] exp_EX_ReadData1, exp_EX_ReadData2;
    logic [31:0] exp_EX_SignExtImm;
    logic [4:0] exp_EX_Rd, exp_EX_Shamt;
    
    // DUT instantiation
    IDEX_Stage dut(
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
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end
    
    // Task to apply reset
    task apply_reset();
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 0;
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
        ID_Rs = 0;
        ID_Rt = 0;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 0;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 0;
        ID_ReadData2 = 0;
        ID_SignExtImm = 0;
        @(posedge clock);
        @(negedge clock);
        reset = 0;
    endtask
    
    // Task to set input values
    task set_inputs(
        input logic link, regdst, alusrcimm,
        input logic [4:0] aluop,
        input logic movn, movz, llsc, memread, memwrite,
        input logic membyte, memhalf, memsignextend,
        input logic left, right, regwrite, memtoreg, reverseendian,
        input logic [4:0] rs, rt,
        input logic wantrs, needrs, wantrt, needrt,
        input logic kernelmode,
        input logic [31:0] restartpc,
        input logic isbds, trap, trapcond, excanerr, mcanerr,
        input logic [31:0] readdata1, readdata2,
        input logic [16:0] signextimm
    );
        ID_Link = link;
        ID_RegDst = regdst;
        ID_ALUSrcImm = alusrcimm;
        ID_ALUOp = aluop;
        ID_Movn = movn;
        ID_Movz = movz;
        ID_LLSC = llsc;
        ID_MemRead = memread;
        ID_MemWrite = memwrite;
        ID_MemByte = membyte;
        ID_MemHalf = memhalf;
        ID_MemSignExtend = memsignextend;
        ID_Left = left;
        ID_Right = right;
        ID_RegWrite = regwrite;
        ID_MemtoReg = memtoreg;
        ID_ReverseEndian = reverseendian;
        ID_Rs = rs;
        ID_Rt = rt;
        ID_WantRsByEX = wantrs;
        ID_NeedRsByEX = needrs;
        ID_WantRtByEX = wantrt;
        ID_NeedRtByEX = needrt;
        ID_KernelMode = kernelmode;
        ID_RestartPC = restartpc;
        ID_IsBDS = isbds;
        ID_Trap = trap;
        ID_TrapCond = trapcond;
        ID_EX_CanErr = excanerr;
        ID_M_CanErr = mcanerr;
        ID_ReadData1 = readdata1;
        ID_ReadData2 = readdata2;
        ID_SignExtImm = signextimm;
    endtask
    
    // Task to capture expected values
    task capture_expected();
        exp_EX_Link = EX_Link;
        exp_EX_ALUSrcImm = EX_ALUSrcImm;
        exp_EX_ALUOp = EX_ALUOp;
        exp_EX_Movn = EX_Movn;
        exp_EX_Movz = EX_Movz;
        exp_EX_LLSC = EX_LLSC;
        exp_EX_MemRead = EX_MemRead;
        exp_EX_MemWrite = EX_MemWrite;
        exp_EX_MemByte = EX_MemByte;
        exp_EX_MemHalf = EX_MemHalf;
        exp_EX_MemSignExtend = EX_MemSignExtend;
        exp_EX_Left = EX_Left;
        exp_EX_Right = EX_Right;
        exp_EX_RegWrite = EX_RegWrite;
        exp_EX_MemtoReg = EX_MemtoReg;
        exp_EX_ReverseEndian = EX_ReverseEndian;
        exp_EX_Rs = EX_Rs;
        exp_EX_Rt = EX_Rt;
        exp_EX_WantRsByEX = EX_WantRsByEX;
        exp_EX_NeedRsByEX = EX_NeedRsByEX;
        exp_EX_WantRtByEX = EX_WantRtByEX;
        exp_EX_NeedRtByEX = EX_NeedRtByEX;
        exp_EX_KernelMode = EX_KernelMode;
        exp_EX_RestartPC = EX_RestartPC;
        exp_EX_IsBDS = EX_IsBDS;
        exp_EX_Trap = EX_Trap;
        exp_EX_TrapCond = EX_TrapCond;
        exp_EX_EX_CanErr = EX_EX_CanErr;
        exp_EX_M_CanErr = EX_M_CanErr;
        exp_EX_ReadData1 = EX_ReadData1;
        exp_EX_ReadData2 = EX_ReadData2;
        exp_EX_SignExtImm = EX_SignExtImm;
        exp_EX_Rd = EX_Rd;
        exp_EX_Shamt = EX_Shamt;
    endtask
    
    // Task to check outputs
    task check_outputs();
        if (EX_Link !== exp_EX_Link) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Link mismatch"); end
        if (EX_ALUSrcImm !== exp_EX_ALUSrcImm) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_ALUSrcImm mismatch"); end
        if (EX_ALUOp !== exp_EX_ALUOp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_ALUOp mismatch"); end
        if (EX_Movn !== exp_EX_Movn) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Movn mismatch"); end
        if (EX_Movz !== exp_EX_Movz) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Movz mismatch"); end
        if (EX_LLSC !== exp_EX_LLSC) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_LLSC mismatch"); end
        if (EX_MemRead !== exp_EX_MemRead) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemRead mismatch"); end
        if (EX_MemWrite !== exp_EX_MemWrite) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemWrite mismatch"); end
        if (EX_MemByte !== exp_EX_MemByte) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemByte mismatch"); end
        if (EX_MemHalf !== exp_EX_MemHalf) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemHalf mismatch"); end
        if (EX_MemSignExtend !== exp_EX_MemSignExtend) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemSignExtend mismatch"); end
        if (EX_Left !== exp_EX_Left) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Left mismatch"); end
        if (EX_Right !== exp_EX_Right) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Right mismatch"); end
        if (EX_RegWrite !== exp_EX_RegWrite) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_RegWrite mismatch"); end
        if (EX_MemtoReg !== exp_EX_MemtoReg) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemtoReg mismatch"); end
        if (EX_ReverseEndian !== exp_EX_ReverseEndian) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_ReverseEndian mismatch"); end
        if (EX_Rs !== exp_EX_Rs) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Rs mismatch"); end
        if (EX_Rt !== exp_EX_Rt) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Rt mismatch"); end
        if (EX_WantRsByEX !== exp_EX_WantRsByEX) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_WantRsByEX mismatch"); end
        if (EX_NeedRsByEX !== exp_EX_NeedRsByEX) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_NeedRsByEX mismatch"); end
        if (EX_WantRtByEX !== exp_EX_WantRtByEX) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_WantRtByEX mismatch"); end
        if (EX_NeedRtByEX !== exp_EX_NeedRtByEX) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_NeedRtByEX mismatch"); end
        if (EX_KernelMode !== exp_EX_KernelMode) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_KernelMode mismatch"); end
        if (EX_RestartPC !== exp_EX_RestartPC) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_RestartPC mismatch"); end
        if (EX_IsBDS !== exp_EX_IsBDS) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_IsBDS mismatch"); end
        if (EX_Trap !== exp_EX_Trap) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Trap mismatch"); end
        if (EX_TrapCond !== exp_EX_TrapCond) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_TrapCond mismatch"); end
        if (EX_EX_CanErr !== exp_EX_EX_CanErr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_EX_CanErr mismatch"); end
        if (EX_M_CanErr !== exp_EX_M_CanErr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_M_CanErr mismatch"); end
        if (EX_ReadData1 !== exp_EX_ReadData1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_ReadData1 mismatch"); end
        if (EX_ReadData2 !== exp_EX_ReadData2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_ReadData2 mismatch"); end
        if (EX_SignExtImm !== exp_EX_SignExtImm) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_SignExtImm mismatch"); end
        if (EX_Rd !== exp_EX_Rd) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Rd mismatch"); end
        if (EX_Shamt !== exp_EX_Shamt) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Shamt mismatch"); end
    endtask
    
    // Test 1: ex_stall_active
    task test_ex_stall_active();
        // Load initial values
        set_inputs(1, 1, 1, 5'b10101, 1, 0, 1, 1, 0, 1, 0, 1, 1, 0, 1, 1, 0,
                   5'b01010, 5'b10100, 1, 0, 1, 0, 1, 32'h12345678, 1, 1, 0, 1, 0,
                   32'hAAAAAAAA, 32'hBBBBBBBB, 17'h1ABCD);
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Flush = 0;
        @(posedge clock);
        @(negedge clock);
        
        // Capture expected values
        capture_expected();
        
        // Change inputs while EX_Stall is asserted
        set_inputs(0, 0, 0, 5'b00000, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0, 1,
                   5'b00000, 5'b00000, 0, 1, 0, 1, 0, 32'hDEADBEEF, 0, 0, 1, 0, 1,
                   32'h11111111, 32'h22222222, 17'h0FFFF);
        EX_Stall = 1;
        @(posedge clock);
        @(negedge clock);
        
        // Check outputs unchanged
        check_outputs();
    endtask
    
    // Test 2: ex_stall_with_id_stall
    task test_ex_stall_with_id_stall();
        // Load initial values
        set_inputs(0, 1, 0, 5'b11011, 0, 1, 1, 0, 1, 0, 1, 0, 1, 1, 0, 1, 1,
                   5'b11111, 5'b00001, 1, 1, 0, 0, 1, 32'h89ABCDEF, 1, 0, 1, 0, 1,
                   32'h33333333, 32'h44444444, 17'h1FFFF);
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Flush = 0;
        @(posedge clock);
        @(negedge clock);
        
        // Capture expected values
        capture_expected();
        
        // Change inputs with both stalls asserted
        set_inputs(1, 0, 1, 5'b00100, 1, 0, 0, 1, 0, 1, 0, 1, 0, 0, 1, 0, 0,
                   5'b00000, 5'b11111, 0, 0, 1, 1, 0, 32'hFFFFFFFF, 0, 1, 0, 1, 0,
                   32'h55555555, 32'h66666666, 17'h10000);
        ID_Stall = 1;
        EX_Stall = 1;
        @(posedge clock);
        @(negedge clock);
        
        // Check outputs unchanged
        check_outputs();
    endtask
    
    // Test 3: ex_stall_with_flush
    task test_ex_stall_with_flush();
        // Load initial values
        set_inputs(1, 0, 1, 5'b01110, 1, 1, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 0,
                   5'b00101, 5'b11010, 0, 1, 1, 0, 1, 32'h13579BDF, 0, 1, 1, 1, 1,
                   32'h77777777, 32'h88888888, 17'h0AAAA);
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Flush = 0;
        @(posedge clock);
        @(negedge clock);
        
        // Capture expected values
        capture_expected();
        
        // Change inputs with flush and EX_Stall asserted
        set_inputs(0, 1, 0, 5'b00000, 0, 0, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 1,
                   5'b00000, 5'b00000, 1, 0, 0, 1, 0, 32'h00000000, 1, 0, 0, 0, 0,
                   32'h99999999, 32'hAAAAAAAA, 17'h15555);
        ID_Flush = 1;
        EX_Stall = 1;
        @(posedge clock);
        @(negedge clock);
        
        // Check outputs unchanged (EX_Stall overrides flush)
        check_outputs();
    endtask
    
    // Test 4: stall_with_changed_operand
    task test_stall_with_changed_operand();
        // Load initial values
        set_inputs(0, 0, 0, 5'b10001, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                   5'b01010, 5'b10101, 0, 0, 0, 0, 0, 32'h0F0F0F0F, 0, 0, 0, 0, 0,
                   32'h12345678, 32'h87654321, 17'h0FFFF);
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Flush = 0;
        @(posedge clock);
        @(negedge clock);
        
        // Capture expected values
        capture_expected();
        
        // Change only operand data while EX_Stall is asserted
        set_inputs(0, 0, 0, 5'b10001, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                   5'b01010, 5'b10101, 0, 0, 0, 0, 0, 32'h0F0F0F0F, 0, 0, 0, 0, 0,
                   32'hDEADBEEF, 32'hCAFEBABE, 17'h0FFFF);
        EX_Stall = 1;
        @(posedge clock);
        @(negedge clock);
        
        // Check outputs unchanged
        check_outputs();
    endtask
    
    // Main test sequence
    initial begin
        apply_reset();
        
        // Run all tests
        test_ex_stall_active();
        test_ex_stall_with_id_stall();
        test_ex_stall_with_flush();
        test_stall_with_changed_operand();
        
        $display("PASS: [REQ_EX_STALL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_EXTRACT_FIELDS =====
module tb_REQ_EXTRACT_FIELDS;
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
    
    // Task to apply stimulus and check
    task check_extract_fields;
        input [16:0] imm;
        input [4:0] expected_rd;
        input [4:0] expected_shamt;
        input [31:0] expected_signext;
        input string test_name;
        reg [31:0] computed_signext;
        begin
            // Compute expected sign extension
            computed_signext = imm[16] ? {15'h7FFF, imm} : {15'h0000, imm};
            
            // Apply stimulus
            @(negedge clock);
            reset = 0;
            ID_Flush = 0;
            ID_Stall = 0;
            EX_Stall = 0;
            ID_SignExtImm = imm;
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
            
            @(posedge clock);
            @(negedge clock);
            
            // Check EX_SignExtImm
            if (EX_SignExtImm !== computed_signext) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] %s: EX_SignExtImm mismatch. Expected %h, got %h", 
                       test_name, computed_signext, EX_SignExtImm); end
            end
            
            // Check EX_Rd - extracted from original 17-bit immediate bits [15:11]
            if (EX_Rd !== imm[15:11]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] %s: EX_Rd mismatch. Expected %h, got %h", 
                       test_name, imm[15:11], EX_Rd); end
            end
            
            // Check EX_Shamt - extracted from original 17-bit immediate bits [10:6]
            if (EX_Shamt !== imm[10:6]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] %s: EX_Shamt mismatch. Expected %h, got %h", 
                       test_name, imm[10:6], EX_Shamt); end
            end
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize inputs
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
        @(negedge clock);
        reset = 0;
        
        // Test 1: rd_field_nonzero - rd=5'b10101, shamt=5'b00000
        // imm[16:0] = 0_10101_00000_00000 = 17'b01010100000000000
        check_extract_fields(17'b01010100000000000, 5'b10101, 5'b00000, 32'h0000A800, "rd_field_nonzero");
        
        // Test 2: shamt_field_nonzero - rd=5'b00000, shamt=5'b01101
        // imm[16:0] = 0_00000_01101_00000 = 17'b0000000110100000
        check_extract_fields(17'b0000000110100000, 5'b00000, 5'b01101, 32'h000001A0, "shamt_field_nonzero");
        
        // Test 3: both_fields_zero - rd=5'b00000, shamt=5'b00000
        // imm[16:0] = 0_00000_00000_00000 = 17'b0
        check_extract_fields(17'b0, 5'b00000, 5'b00000, 32'h00000000, "both_fields_zero");
        
        // Test 4: both fields nonzero with sign extension
        // rd=5'b11111, shamt=5'b11111, sign bit=1
        // imm[16:0] = 1_11111_11111_11111 = 17'b11111111111111111
        check_extract_fields(17'b11111111111111111, 5'b11111, 5'b11111, 32'hFFFFFFFF, "both_fields_nonzero_signext");
        
        // Test 5: rd field with sign extension
        // rd=5'b10101, shamt=5'b00000, sign bit=1
        // imm[16:0] = 1_10101_00000_00000 = 17'b11010100000000000
        check_extract_fields(17'b11010100000000000, 5'b10101, 5'b00000, 32'hFFFFA800, "rd_field_signext");
        
        // Test 6: shamt field with sign extension
        // rd=5'b00000, shamt=5'b01101, sign bit=1
        // imm[16:0] = 1_00000_01101_00000 = 17'b1000000110100000
        check_extract_fields(17'b1000000110100000, 5'b00000, 5'b01101, 32'hFFFF8340, "shamt_field_signext");
        
        $display("PASS: [REQ_EXTRACT_FIELDS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module idex_stage_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_EX_STALL u_REQ_EX_STALL();
    tb_REQ_EXTRACT_FIELDS u_REQ_EXTRACT_FIELDS();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_EX_STALL.__req_done && u_REQ_EXTRACT_FIELDS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
