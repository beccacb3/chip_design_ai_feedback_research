`timescale 1ns/1ps

module tb_REQ_LINK_REG_DST;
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
    
    // Task to apply stimulus and check EX_LinkRegDst
    task check_link_reg_dst;
        input test_link;
        input test_regdst;
        input [1:0] expected;
        input [31:0] test_imm;
        begin
            // Set inputs
            ID_Link = test_link;
            ID_RegDst = test_regdst;
            ID_SignExtImm = test_imm[16:0];
            
            // Wait for combinational logic to settle
            #1;
            
            // Check EX_LinkRegDst
            if (EX_LinkRegDst !== expected) begin
                $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst = %02b, expected %02b (Link=%0b, RegDst=%0b)", 
                       EX_LinkRegDst, expected, test_link, test_regdst);
            end
            
            // Also check EX_Link is correct
            if (EX_Link !== test_link) begin
                $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_Link = %0b, expected %0b", EX_Link, test_link);
            end
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize all inputs
        reset = 1;
        #10;
        reset = 0;
        #10;
        
        // Test 1: Link operation (ID_Link=1, ID_RegDst=0)
        // Expected: EX_LinkRegDst = 2'b10
        check_link_reg_dst(1, 0, 2'b10, 17'h00000);
        
        // Test 2: Link operation (ID_Link=1, ID_RegDst=1)
        // Expected: EX_LinkRegDst = 2'b10 (link takes priority)
        check_link_reg_dst(1, 1, 2'b10, 17'h00000);
        
        // Test 3: rd destination (ID_Link=0, ID_RegDst=1)
        // Expected: EX_LinkRegDst = 2'b01
        check_link_reg_dst(0, 1, 2'b01, 17'h00000);
        
        // Test 4: rt destination (ID_Link=0, ID_RegDst=0)
        // Expected: EX_LinkRegDst = 2'b00
        check_link_reg_dst(0, 0, 2'b00, 17'h00000);
        
        // Test 5: Verify with different immediate values
        // Link operation with non-zero immediate
        check_link_reg_dst(1, 0, 2'b10, 17'h1FFFF);
        
        // Test 6: rd destination with non-zero immediate
        check_link_reg_dst(0, 1, 2'b01, 17'h0AAAA);
        
        // Test 7: rt destination with non-zero immediate
        check_link_reg_dst(0, 0, 2'b00, 17'h15555);
        
        // Test 8: Verify through clock edge (pipeline behavior)
        // Set inputs and clock through
        ID_Link = 0;
        ID_RegDst = 1;
        ID_SignExtImm = 17'h00000;
        #10; // Wait for clock edge
        
        // Check EX_LinkRegDst after clock edge
        if (EX_LinkRegDst !== 2'b01) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] After clock edge, EX_LinkRegDst = %02b, expected 2'b01", EX_LinkRegDst);
        end
        
        // Test 9: Verify through clock edge with link
        ID_Link = 1;
        ID_RegDst = 0;
        #10; // Wait for clock edge
        
        if (EX_LinkRegDst !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] After clock edge, EX_LinkRegDst = %02b, expected 2'b10", EX_LinkRegDst);
        end
        
        // Test 10: Verify through clock edge with rt
        ID_Link = 0;
        ID_RegDst = 0;
        #10; // Wait for clock edge
        
        if (EX_LinkRegDst !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] After clock edge, EX_LinkRegDst = %02b, expected 2'b00", EX_LinkRegDst);
        end
        
        // Test 11: Verify reset behavior
        reset = 1;
        #10;
        reset = 0;
        #10;
        
        // After reset, EX_LinkRegDst should be 2'b00 (default)
        if (EX_LinkRegDst !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] After reset, EX_LinkRegDst = %02b, expected 2'b00", EX_LinkRegDst);
        end
        
        // Test 12: Verify flush behavior
        // Set up a link operation
        ID_Link = 1;
        ID_RegDst = 0;
        #10; // Clock edge to capture
        if (EX_LinkRegDst !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Before flush, EX_LinkRegDst = %02b, expected 2'b10", EX_LinkRegDst);
        end
        
        // Apply flush
        ID_Flush = 1;
        #10; // Clock edge
        ID_Flush = 0;
        #10;
        
        // After flush, EX_LinkRegDst should be 2'b00
        if (EX_LinkRegDst !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] After flush, EX_LinkRegDst = %02b, expected 2'b00", EX_LinkRegDst);
        end
        
        // Test 13: Verify stall behavior
        // Set up a link operation
        ID_Link = 1;
        ID_RegDst = 0;
        #10; // Clock edge to capture
        if (EX_LinkRegDst !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Before stall, EX_LinkRegDst = %02b, expected 2'b10", EX_LinkRegDst);
        end
        
        // Apply stall
        EX_Stall = 1;
        #10; // Clock edge
        EX_Stall = 0;
        #10;
        
        // After stall, EX_LinkRegDst should remain 2'b10
        if (EX_LinkRegDst !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] After stall, EX_LinkRegDst = %02b, expected 2'b10", EX_LinkRegDst);
        end
        
        $display("PASS: [REQ_LINK_REG_DST]");
        $finish;
    end
    
endmodule
