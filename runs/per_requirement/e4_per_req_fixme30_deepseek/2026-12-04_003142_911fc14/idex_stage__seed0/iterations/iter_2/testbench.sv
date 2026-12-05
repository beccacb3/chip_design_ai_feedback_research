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
    task check_all_zero;
        input string scenario;
        begin
            if (EX_Link !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_Link not zero", scenario); end
            if (EX_LinkRegDst !== 2'b00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_LinkRegDst not zero", scenario); end
            if (EX_ALUSrcImm !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_ALUSrcImm not zero", scenario); end
            if (EX_ALUOp !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_ALUOp not zero", scenario); end
            if (EX_Movn !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_Movn not zero", scenario); end
            if (EX_Movz !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_Movz not zero", scenario); end
            if (EX_LLSC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_LLSC not zero", scenario); end
            if (EX_MemRead !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_MemRead not zero", scenario); end
            if (EX_MemWrite !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_MemWrite not zero", scenario); end
            if (EX_MemByte !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_MemByte not zero", scenario); end
            if (EX_MemHalf !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_MemHalf not zero", scenario); end
            if (EX_MemSignExtend !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_MemSignExtend not zero", scenario); end
            if (EX_Left !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_Left not zero", scenario); end
            if (EX_Right !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_Right not zero", scenario); end
            if (EX_RegWrite !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_RegWrite not zero", scenario); end
            if (EX_MemtoReg !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_MemtoReg not zero", scenario); end
            if (EX_ReverseEndian !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_ReverseEndian not zero", scenario); end
            if (EX_Rs !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_Rs not zero", scenario); end
            if (EX_Rt !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_Rt not zero", scenario); end
            if (EX_WantRsByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_WantRsByEX not zero", scenario); end
            if (EX_NeedRsByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_NeedRsByEX not zero", scenario); end
            if (EX_WantRtByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_WantRtByEX not zero", scenario); end
            if (EX_NeedRtByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_NeedRtByEX not zero", scenario); end
            if (EX_KernelMode !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_KernelMode not zero", scenario); end
            if (EX_RestartPC !== 32'h00000000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_RestartPC not zero", scenario); end
            if (EX_IsBDS !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_IsBDS not zero", scenario); end
            if (EX_Trap !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_Trap not zero", scenario); end
            if (EX_TrapCond !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_TrapCond not zero", scenario); end
            if (EX_EX_CanErr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_EX_CanErr not zero", scenario); end
            if (EX_M_CanErr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_M_CanErr not zero", scenario); end
            if (EX_ReadData1 !== 32'h00000000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_ReadData1 not zero", scenario); end
            if (EX_ReadData2 !== 32'h00000000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_ReadData2 not zero", scenario); end
            if (EX_SignExtImm !== 32'h00000000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_SignExtImm not zero", scenario); end
            if (EX_Rd !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_Rd not zero", scenario); end
            if (EX_Shamt !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - EX_Shamt not zero", scenario); end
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
    
    // Test 1: reset_active - reset with no stall/flush
    initial begin
        // Initialize
        reset = 1;
        apply_zero_inputs();
        @(negedge clock);
        #1;
        check_all_zero("reset_active");
        
        // Release reset and apply non-zero inputs
        reset = 0;
        apply_nonzero_inputs();
        @(negedge clock);
        #1;
        
        // Check that data was captured
        if (EX_Link !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active - data not captured after reset release"); end
        
        // Apply reset again
        reset = 1;
        @(negedge clock);
        #1;
        check_all_zero("reset_active_after_data");
        
        // Cleanup
        reset = 0;
        apply_zero_inputs();
        @(negedge clock);
        #1;
    end
    
    // Test 2: reset_with_stall
    initial begin
        // Wait for test 1 to complete
        #50;
        
        // Apply non-zero inputs with stall
        reset = 0;
        apply_nonzero_inputs();
        ID_Stall = 1;
        EX_Stall = 1;
        @(negedge clock);
        #1;
        
        // Assert reset while stalled
        reset = 1;
        @(negedge clock);
        #1;
        check_all_zero("reset_with_stall");
        
        // Cleanup
        reset = 0;
        apply_zero_inputs();
        ID_Stall = 0;
        EX_Stall = 0;
        @(negedge clock);
        #1;
    end
    
    // Test 3: reset_with_flush
    initial begin
        // Wait for test 2 to complete
        #100;
        
        // Apply non-zero inputs with flush
        reset = 0;
        apply_nonzero_inputs();
        ID_Flush = 1;
        @(negedge clock);
        #1;
        
        // Assert reset while flush is active
        reset = 1;
        @(negedge clock);
        #1;
        check_all_zero("reset_with_flush");
        
        // Cleanup
        reset = 0;
        apply_zero_inputs();
        ID_Flush = 0;
        @(negedge clock);
        #1;
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_SIGN_EXTEND_IMMEDIATE =====
module tb_REQ_SIGN_EXTEND_IMMEDIATE;
    reg __req_done = 1'b0;
    // DUT signals
    reg clock = 0;
    reg reset = 0;
    reg ID_Flush = 0;
    reg ID_Stall = 0;
    reg EX_Stall = 0;
    reg ID_Link = 0;
    reg ID_RegDst = 0;
    reg ID_ALUSrcImm = 0;
    reg [4:0] ID_ALUOp = 0;
    reg ID_Movn = 0;
    reg ID_Movz = 0;
    reg ID_LLSC = 0;
    reg ID_MemRead = 0;
    reg ID_MemWrite = 0;
    reg ID_MemByte = 0;
    reg ID_MemHalf = 0;
    reg ID_MemSignExtend = 0;
    reg ID_Left = 0;
    reg ID_Right = 0;
    reg ID_RegWrite = 0;
    reg ID_MemtoReg = 0;
    reg ID_ReverseEndian = 0;
    reg [4:0] ID_Rs = 0;
    reg [4:0] ID_Rt = 0;
    reg ID_WantRsByEX = 0;
    reg ID_NeedRsByEX = 0;
    reg ID_WantRtByEX = 0;
    reg ID_NeedRtByEX = 0;
    reg ID_KernelMode = 0;
    reg [31:0] ID_RestartPC = 0;
    reg ID_IsBDS = 0;
    reg ID_Trap = 0;
    reg ID_TrapCond = 0;
    reg ID_EX_CanErr = 0;
    reg ID_M_CanErr = 0;
    reg [31:0] ID_ReadData1 = 0;
    reg [31:0] ID_ReadData2 = 0;
    reg [16:0] ID_SignExtImm = 0;
    
    // DUT outputs
    wire EX_Link;
    wire [1:0] EX_LinkRegDst;
    wire EX_ALUSrcImm;
    wire [4:0] EX_ALUOp;
    wire EX_Movn;
    wire EX_Movz;
    wire EX_LLSC;
    wire EX_MemRead;
    wire EX_MemWrite;
    wire EX_MemByte;
    wire EX_MemHalf;
    wire EX_MemSignExtend;
    wire EX_Left;
    wire EX_Right;
    wire EX_RegWrite;
    wire EX_MemtoReg;
    wire EX_ReverseEndian;
    wire [4:0] EX_Rs;
    wire [4:0] EX_Rt;
    wire EX_WantRsByEX;
    wire EX_NeedRsByEX;
    wire EX_WantRtByEX;
    wire EX_NeedRtByEX;
    wire EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire EX_IsBDS;
    wire EX_Trap;
    wire EX_TrapCond;
    wire EX_EX_CanErr;
    wire EX_M_CanErr;
    wire [31:0] EX_ReadData1;
    wire [31:0] EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0] EX_Rd;
    wire [4:0] EX_Shamt;
    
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
        input [16:0] test_imm;
        input [31:0] expected;
        begin
            // Apply stimulus
            @(negedge clock);
            ID_SignExtImm = test_imm;
            ID_Stall = 0;
            EX_Stall = 0;
            ID_Flush = 0;
            
            // Wait for positive edge and settle
            @(posedge clock);
            #1;
            
            // Check output
            if (EX_SignExtImm !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Sign extension mismatch: input=%0d, expected=%0d, got=%0d", 
                       test_imm, expected, EX_SignExtImm); end
            end
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize
        reset = 1;
        @(negedge clock);
        @(posedge clock);
        #1;
        reset = 0;
        
        // Test 1: Positive immediate (bit 16 = 0)
        check_sign_extend(17'h00000, 32'h00000000);
        check_sign_extend(17'h00001, 32'h00000001);
        check_sign_extend(17'h07FFF, 32'h00007FFF);
        check_sign_extend(17'h00010, 32'h00000010);
        
        // Test 2: Negative immediate (bit 16 = 1)
        check_sign_extend(17'h10000, 32'hFFFF0000);
        check_sign_extend(17'h1FFFF, 32'hFFFFFFFF);
        check_sign_extend(17'h18000, 32'hFFFF8000);
        check_sign_extend(17'h1FFFE, 32'hFFFFFFFE);
        
        // Test 3: Zero immediate
        check_sign_extend(17'h00000, 32'h00000000);
        
        // Test 4: Boundary values
        check_sign_extend(17'h0FFFF, 32'h0000FFFF);  // Max positive
        check_sign_extend(17'h10000, 32'hFFFF0000);  // Min negative
        
        // Test 5: Stall behavior - should not update
        @(negedge clock);
        ID_SignExtImm = 17'h12345;
        EX_Stall = 1;
        @(posedge clock);
        #1;
        if (EX_SignExtImm !== 32'hFFFF0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Stall should preserve previous value"); end
        end
        EX_Stall = 0;
        
        // Test 6: Reset behavior
        @(negedge clock);
        reset = 1;
        @(posedge clock);
        #1;
        if (EX_SignExtImm !== 32'h00000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Reset should clear sign-extended immediate"); end
        end
        reset = 0;
        
        $display("PASS: [REQ_SIGN_EXTEND_IMMEDIATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_LINK_REG_DST =====
module tb_REQ_LINK_REG_DST;
    reg __req_done = 1'b0;
    // DUT signals
    logic clock;
    logic reset;
    logic ID_Flush, ID_Stall, EX_Stall;
    logic ID_Link, ID_RegDst;
    logic ID_ALUSrcImm;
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
    
    // Task to apply stimulus and check EX_LinkRegDst after clock edge
    task check_link_reg_dst(input logic link, input logic regdst, input logic [1:0] expected);
        begin
            // Apply stimulus at negedge
            @(negedge clock);
            ID_Link = link;
            ID_RegDst = regdst;
            ID_Flush = 0;
            ID_Stall = 0;
            EX_Stall = 0;
            
            // Wait for positive edge to update registered outputs
            @(posedge clock);
            #1; // Small delay to allow combinational logic to settle
            
            // Check combinational output
            if (EX_LinkRegDst !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst = %b, expected %b (Link=%b, RegDst=%b)", 
                       EX_LinkRegDst, expected, link, regdst); end
            end
            
            // Also check EX_Link is correct
            if (EX_Link !== link) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_Link = %b, expected %b", EX_Link, link); end
            end
        end
    endtask
    
    // Test procedure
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
        
        // Apply reset
        @(negedge clock);
        reset = 1;
        @(negedge clock);
        reset = 0;
        @(posedge clock);
        #1;
        
        // Verify reset state
        if (EX_LinkRegDst !== 2'b00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst not cleared after reset"); end
        end
        
        // Test 1: link_operation (Link=1, RegDst=0)
        check_link_reg_dst(1, 0, 2'b10);
        
        // Test 2: link_operation (Link=1, RegDst=1) - Link takes priority
        check_link_reg_dst(1, 1, 2'b10);
        
        // Test 3: rd_destination (Link=0, RegDst=1)
        check_link_reg_dst(0, 1, 2'b01);
        
        // Test 4: rt_destination (Link=0, RegDst=0)
        check_link_reg_dst(0, 0, 2'b00);
        
        // Test 5: Verify combinational nature - change inputs without clock edge
        // First set up a known state
        @(negedge clock);
        ID_Link = 1;
        ID_RegDst = 0;
        @(posedge clock);
        #1;
        if (EX_LinkRegDst !== 2'b10) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] Combinational check failed for Link=1, RegDst=0"); end
        end
        
        // Now change inputs without clock edge - should not affect registered outputs
        @(negedge clock);
        ID_Link = 0;
        ID_RegDst = 1;
        #1;
        // EX_LinkRegDst should still be 2'b10 since registered values haven't changed
        if (EX_LinkRegDst !== 2'b10) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst changed without clock edge"); end
        end
        
        // Now apply clock edge to update
        @(posedge clock);
        #1;
        if (EX_LinkRegDst !== 2'b01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] Combinational check failed for Link=0, RegDst=1"); end
        end
        
        // Test 6: Verify that EX_LinkRegDst is not affected by stalls or flushes
        // (since it's combinational from EX_Link and EX_RegDst)
        @(negedge clock);
        ID_Link = 1;
        ID_RegDst = 0;
        ID_Stall = 1;
        EX_Stall = 1;
        ID_Flush = 1;
        @(posedge clock);
        #1;
        // With stall, EX_Link and EX_RegDst should maintain previous values
        // Previous values were Link=0, RegDst=1, so EX_LinkRegDst should be 2'b01
        if (EX_LinkRegDst !== 2'b01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst affected by stall/flush incorrectly"); end
        end
        
        // Test 7: Verify through clock edge that EX_Link and EX_RegDst are properly registered
        @(negedge clock);
        ID_Link = 0;
        ID_RegDst = 1;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Flush = 0;
        @(posedge clock);
        #1;
        if (EX_LinkRegDst !== 2'b01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] Registered EX_LinkRegDst incorrect after clock edge"); end
        end
        
        // Test 8: Verify reset clears EX_Link and EX_RegDst
        @(negedge clock);
        reset = 1;
        @(posedge clock);
        #1;
        reset = 0;
        if (EX_LinkRegDst !== 2'b00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst not cleared after reset"); end
        end
        
        $display("PASS: [REQ_LINK_REG_DST]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module idex_stage_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_SIGN_EXTEND_IMMEDIATE u_REQ_SIGN_EXTEND_IMMEDIATE();
    tb_REQ_LINK_REG_DST u_REQ_LINK_REG_DST();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_SIGN_EXTEND_IMMEDIATE.__req_done && u_REQ_LINK_REG_DST.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
