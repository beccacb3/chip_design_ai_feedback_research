`timescale 1ns/1ps

module tb_REQ_RESET;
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
            if (EX_Link !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_Link not zero after reset");
            if (EX_LinkRegDst !== 2'b00) $fatal(1, "FAIL: [REQ_RESET] EX_LinkRegDst not zero after reset");
            if (EX_ALUSrcImm !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_ALUSrcImm not zero after reset");
            if (EX_ALUOp !== 5'b00000) $fatal(1, "FAIL: [REQ_RESET] EX_ALUOp not zero after reset");
            if (EX_Movn !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_Movn not zero after reset");
            if (EX_Movz !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_Movz not zero after reset");
            if (EX_LLSC !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_LLSC not zero after reset");
            if (EX_MemRead !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_MemRead not zero after reset");
            if (EX_MemWrite !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_MemWrite not zero after reset");
            if (EX_MemByte !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_MemByte not zero after reset");
            if (EX_MemHalf !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_MemHalf not zero after reset");
            if (EX_MemSignExtend !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_MemSignExtend not zero after reset");
            if (EX_Left !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_Left not zero after reset");
            if (EX_Right !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_Right not zero after reset");
            if (EX_RegWrite !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_RegWrite not zero after reset");
            if (EX_MemtoReg !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_MemtoReg not zero after reset");
            if (EX_ReverseEndian !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_ReverseEndian not zero after reset");
            if (EX_Rs !== 5'b00000) $fatal(1, "FAIL: [REQ_RESET] EX_Rs not zero after reset");
            if (EX_Rt !== 5'b00000) $fatal(1, "FAIL: [REQ_RESET] EX_Rt not zero after reset");
            if (EX_WantRsByEX !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_WantRsByEX not zero after reset");
            if (EX_NeedRsByEX !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRsByEX not zero after reset");
            if (EX_WantRtByEX !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_WantRtByEX not zero after reset");
            if (EX_NeedRtByEX !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRtByEX not zero after reset");
            if (EX_KernelMode !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_KernelMode not zero after reset");
            if (EX_RestartPC !== 32'h00000000) $fatal(1, "FAIL: [REQ_RESET] EX_RestartPC not zero after reset");
            if (EX_IsBDS !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_IsBDS not zero after reset");
            if (EX_Trap !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_Trap not zero after reset");
            if (EX_TrapCond !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_TrapCond not zero after reset");
            if (EX_EX_CanErr !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_EX_CanErr not zero after reset");
            if (EX_M_CanErr !== 0) $fatal(1, "FAIL: [REQ_RESET] EX_M_CanErr not zero after reset");
            if (EX_ReadData1 !== 32'h00000000) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData1 not zero after reset");
            if (EX_ReadData2 !== 32'h00000000) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData2 not zero after reset");
            if (EX_SignExtImm !== 32'h00000000) $fatal(1, "FAIL: [REQ_RESET] EX_SignExtImm not zero after reset");
            if (EX_Rd !== 5'b00000) $fatal(1, "FAIL: [REQ_RESET] EX_Rd not zero after reset");
            if (EX_Shamt !== 5'b00000) $fatal(1, "FAIL: [REQ_RESET] EX_Shamt not zero after reset");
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
        if (EX_Link !== 1) $fatal(1, "FAIL: [REQ_RESET] EX_Link not propagated after reset deassertion");
        if (EX_ALUOp !== 5'b10101) $fatal(1, "FAIL: [REQ_RESET] EX_ALUOp not propagated after reset deassertion");
        if (EX_Rs !== 5'b10101) $fatal(1, "FAIL: [REQ_RESET] EX_Rs not propagated after reset deassertion");
        if (EX_Rt !== 5'b01010) $fatal(1, "FAIL: [REQ_RESET] EX_Rt not propagated after reset deassertion");
        if (EX_RestartPC !== 32'hDEADBEEF) $fatal(1, "FAIL: [REQ_RESET] EX_RestartPC not propagated after reset deassertion");
        if (EX_ReadData1 !== 32'h12345678) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData1 not propagated after reset deassertion");
        if (EX_ReadData2 !== 32'h9ABCDEF0) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData2 not propagated after reset deassertion");
        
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
        $finish;
    end
    
endmodule
