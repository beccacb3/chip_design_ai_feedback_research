`timescale 1ns/1ps

module tb_REQ_SIGN_EXTEND_IMMEDIATE;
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
                $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Sign extension mismatch: input=%0d, expected=%0d, got=%0d", 
                       test_imm, expected, EX_SignExtImm);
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
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Stall should preserve previous value");
        end
        EX_Stall = 0;
        
        // Test 6: Flush behavior - should reset to zero
        @(negedge clock);
        ID_Flush = 1;
        @(posedge clock);
        #1;
        if (EX_SignExtImm !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Flush should reset sign-extended immediate to zero");
        end
        ID_Flush = 0;
        
        // Test 7: Reset behavior
        @(negedge clock);
        reset = 1;
        @(posedge clock);
        #1;
        if (EX_SignExtImm !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Reset should clear sign-extended immediate");
        end
        reset = 0;
        
        $display("PASS: [REQ_SIGN_EXTEND_IMMEDIATE]");
        $finish;
    end
    
endmodule
