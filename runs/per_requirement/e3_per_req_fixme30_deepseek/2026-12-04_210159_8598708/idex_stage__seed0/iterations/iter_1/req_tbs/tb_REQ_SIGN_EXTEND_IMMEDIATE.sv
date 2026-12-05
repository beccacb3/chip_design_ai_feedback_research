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
    
    // Task to apply reset
    task apply_reset();
        begin
            reset = 1;
            @(negedge clock);
            @(negedge clock);
            reset = 0;
        end
    endtask
    
    // Task to set input and wait for output
    task test_sign_extend(input [16:0] imm_value, input string scenario);
        reg [31:0] expected;
        begin
            // Set inputs
            ID_SignExtImm = imm_value;
            ID_Flush = 0;
            ID_Stall = 0;
            EX_Stall = 0;
            
            // Wait for rising edge and then sample after settling
            @(posedge clock);
            #1; // Small delay to avoid race
            
            // Calculate expected value
            if (imm_value[16])
                expected = {15'h7FFF, imm_value};
            else
                expected = {15'h0000, imm_value};
            
            // Check EX_SignExtImm
            if (EX_SignExtImm !== expected) begin
                $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] %s: Expected EX_SignExtImm = %h, got %h", 
                       scenario, expected, EX_SignExtImm);
            end
            
            // Check EX_Rd and EX_Shamt (extracted from sign-extended immediate)
            if (EX_Rd !== expected[20:16]) begin
                $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] %s: Expected EX_Rd = %h, got %h",
                       scenario, expected[20:16], EX_Rd);
            end
            
            if (EX_Shamt !== expected[10:6]) begin
                $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] %s: Expected EX_Shamt = %h, got %h",
                       scenario, expected[10:6], EX_Shamt);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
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
        
        // Apply reset
        apply_reset();
        
        // Test 1: Positive immediate (bit 16 = 0)
        test_sign_extend(17'h00001, "positive_immediate");
        
        // Test 2: Negative immediate (bit 16 = 1)
        test_sign_extend(17'h1FFFF, "negative_immediate");
        
        // Test 3: Zero immediate
        test_sign_extend(17'h00000, "zero_immediate");
        
        // Test 4: Additional positive edge case (max positive)
        test_sign_extend(17'h07FFF, "positive_max");
        
        // Test 5: Additional negative edge case (min negative)
        test_sign_extend(17'h10000, "negative_min");
        
        // Test 6: Verify stall behavior doesn't affect sign extension
        ID_SignExtImm = 17'h0000A;
        ID_Stall = 1;
        @(posedge clock);
        #1;
        // During stall, output should remain from previous test
        if (EX_SignExtImm !== {15'h0000, 17'h10000}) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] stall_behavior: Expected EX_SignExtImm = %h, got %h",
                   {15'h0000, 17'h10000}, EX_SignExtImm);
        end
        ID_Stall = 0;
        
        // Test 7: Verify flush behavior
        ID_SignExtImm = 17'h1FFFF;
        ID_Flush = 1;
        @(posedge clock);
        #1;
        // After flush, output should be zero
        if (EX_SignExtImm !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] flush_behavior: Expected EX_SignExtImm = 0, got %h",
                   EX_SignExtImm);
        end
        ID_Flush = 0;
        
        // Test 8: Verify EX_Stall behavior
        ID_SignExtImm = 17'h0000F;
        EX_Stall = 1;
        @(posedge clock);
        #1;
        // During EX stall, output should remain from previous state (zero after flush)
        if (EX_SignExtImm !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] ex_stall_behavior: Expected EX_SignExtImm = 0, got %h",
                   EX_SignExtImm);
        end
        EX_Stall = 0;
        
        // Final test: Normal operation after stalls
        test_sign_extend(17'h0FFFF, "after_stalls");
        
        $display("PASS: [REQ_SIGN_EXTEND_IMMEDIATE]");
        $finish;
    end
    
endmodule
