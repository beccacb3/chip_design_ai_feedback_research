`timescale 1ns/1ps

module tb_REQ_LINK_REG_DST;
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
                $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst = %b, expected %b (Link=%b, RegDst=%b)", 
                       EX_LinkRegDst, expected, link, regdst);
            end
            
            // Also check EX_Link is correct
            if (EX_Link !== link) begin
                $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_Link = %b, expected %b", EX_Link, link);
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
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst not cleared after reset");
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
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Combinational check failed for Link=1, RegDst=0");
        end
        
        // Now change inputs without clock edge - should not affect registered outputs
        @(negedge clock);
        ID_Link = 0;
        ID_RegDst = 1;
        #1;
        // EX_LinkRegDst should still be 2'b10 since registered values haven't changed
        if (EX_LinkRegDst !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst changed without clock edge");
        end
        
        // Now apply clock edge to update
        @(posedge clock);
        #1;
        if (EX_LinkRegDst !== 2'b01) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Combinational check failed for Link=0, RegDst=1");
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
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst affected by stall/flush incorrectly");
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
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Registered EX_LinkRegDst incorrect after clock edge");
        end
        
        // Test 8: Verify reset clears EX_Link and EX_RegDst
        @(negedge clock);
        reset = 1;
        @(posedge clock);
        #1;
        reset = 0;
        if (EX_LinkRegDst !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst not cleared after reset");
        end
        
        $display("PASS: [REQ_LINK_REG_DST]");
        $finish;
    end
    
endmodule
